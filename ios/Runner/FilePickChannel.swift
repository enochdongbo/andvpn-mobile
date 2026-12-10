import Flutter
import UIKit
import UniformTypeIdentifiers

/// Document / image pick + share for Profiles (mirrors Android FilePickChannel).
enum FilePickChannel {
  static let name = "com.andgroupco.andvpn/files"
  fileprivate static let maxGeoAssetBytes = 50 * 1024 * 1024

  private static weak var presenter: UIViewController?
  private static var pending: FlutterResult?
  private static var pendingGeoAssetPick = false

  static func register(messenger: FlutterBinaryMessenger, presenter: UIViewController?) {
    Self.presenter = presenter
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "pickConfigFile":
        presentDocumentPicker(result: result, imagesOnly: false, geoAssetsOnly: false)
      case "pickQrImage":
        presentDocumentPicker(result: result, imagesOnly: true, geoAssetsOnly: false)
      case "pickGeoAssetFile":
        presentDocumentPicker(result: result, imagesOnly: false, geoAssetsOnly: true)
      case "shareTextFile":
        guard
          let args = call.arguments as? [String: Any],
          let text = args["text"] as? String
        else {
          result(
            FlutterError(code: "bad_args", message: "text required", details: nil)
          )
          return
        }
        let filename = (args["filename"] as? String)?.trimmingCharacters(
          in: .whitespacesAndNewlines
        )
        let name = (filename?.isEmpty == false) ? filename! : "profile.andvpn"
        shareText(text, filename: name, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func presentDocumentPicker(
    result: @escaping FlutterResult,
    imagesOnly: Bool,
    geoAssetsOnly: Bool
  ) {
    guard pending == nil else {
      result(FlutterError(code: "busy", message: "Picker already open", details: nil))
      return
    }
    guard let host = topController() else {
      result(FlutterError(code: "no_ui", message: "No presenter", details: nil))
      return
    }
    pending = result
    pendingGeoAssetPick = geoAssetsOnly
    let types: [UTType]
    if imagesOnly {
      types = [.image, .png, .jpeg, .webP]
    } else if geoAssetsOnly {
      types = [.data, .item]
    } else {
      types = [.json, .plainText, .data, .item]
    }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: types)
    picker.delegate = FilePickDelegate.shared
    picker.allowsMultipleSelection = false
    host.present(picker, animated: true)
  }

  private static func shareText(
    _ text: String,
    filename: String,
    result: @escaping FlutterResult
  ) {
    guard let host = topController() else {
      result(FlutterError(code: "no_ui", message: "No presenter", details: nil))
      return
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
    do {
      try text.write(to: url, atomically: true, encoding: .utf8)
    } catch {
      result(FlutterError(code: "share_failed", message: error.localizedDescription, details: nil))
      return
    }
    let vc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
    if let pop = vc.popoverPresentationController {
      pop.sourceView = host.view
      pop.sourceRect = CGRect(x: host.view.bounds.midX, y: host.view.bounds.midY, width: 1, height: 1)
    }
    host.present(vc, animated: true) {
      result(true)
    }
  }

  fileprivate static func finish(_ value: Any?) {
    pending?(value)
    pending = nil
    pendingGeoAssetPick = false
  }

  fileprivate static func fail(_ message: String) {
    pending?(
      FlutterError(code: "read_failed", message: message, details: nil)
    )
    pending = nil
    pendingGeoAssetPick = false
  }

  fileprivate static var isPickingGeoAsset: Bool { pendingGeoAssetPick }

  private static func topController() -> UIViewController? {
    if let presenter { return presenter }
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window = scenes.flatMap(\.windows).first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}

private final class FilePickDelegate: NSObject, UIDocumentPickerDelegate {
  static let shared = FilePickDelegate()

  func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
  ) {
    guard let url = urls.first else {
      FilePickChannel.finish(nil)
      return
    }
    let access = url.startAccessingSecurityScopedResource()
    defer {
      if access { url.stopAccessingSecurityScopedResource() }
    }
    // Image path vs text content — detect by extension / UTI.
    let ext = url.pathExtension.lowercased()
    if FilePickChannel.isPickingGeoAsset {
      guard ext == "dat" else {
        FilePickChannel.fail("Choose a .dat Geo asset file")
        return
      }
      do {
        let values = try url.resourceValues(forKeys: [.fileSizeKey])
        guard let size = values.fileSize, size > 0 else {
          FilePickChannel.fail("Geo asset is empty or its size is unavailable")
          return
        }
        guard size <= FilePickChannel.maxGeoAssetBytes else {
          FilePickChannel.fail("Geo asset exceeds the 50 MiB size limit")
          return
        }
        let destination = FileManager.default.temporaryDirectory
          .appendingPathComponent("geo-\(UUID().uuidString).dat")
        try FileManager.default.copyItem(at: url, to: destination)
        FilePickChannel.finish([
          "path": destination.path,
          "name": url.lastPathComponent,
        ])
      } catch {
        FilePickChannel.fail(error.localizedDescription)
      }
      return
    }
    let isImage = ["png", "jpg", "jpeg", "webp", "gif", "bmp", "heic"].contains(ext)
    if isImage {
      // Copy into tmp so mobile_scanner can open without security scope.
      let dest = FileManager.default.temporaryDirectory
        .appendingPathComponent("qr-\(UUID().uuidString).\(ext.isEmpty ? "img" : ext)")
      do {
        if FileManager.default.fileExists(atPath: dest.path) {
          try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: url, to: dest)
        FilePickChannel.finish(dest.path)
      } catch {
        FilePickChannel.fail(error.localizedDescription)
      }
      return
    }
    do {
      let text = try String(contentsOf: url, encoding: .utf8)
      FilePickChannel.finish([
        "text": text,
        "name": url.lastPathComponent,
      ])
    } catch {
      FilePickChannel.fail(error.localizedDescription)
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    FilePickChannel.finish(nil)
  }
}
