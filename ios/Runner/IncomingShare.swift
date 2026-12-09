import Flutter
import Foundation
import UIKit

/// Open-with / share import bridge for `.andvpn` and `andvpn://`.
///
/// Channels mirror Android: method `com.andgroupco.andvpn/import`,
/// events `com.andgroupco.andvpn/import_events`.
enum IncomingShare {
  static let methodChannelName = "com.andgroupco.andvpn/import"
  static let eventChannelName = "com.andgroupco.andvpn/import_events"

  private static var pending: [String: Any]?
  private static var eventSink: FlutterEventSink?

  static func register(messenger: FlutterBinaryMessenger) {
    let methods = FlutterMethodChannel(
      name: methodChannelName,
      binaryMessenger: messenger
    )
    methods.setMethodCallHandler { call, result in
      switch call.method {
      case "consumeIncoming":
        let payload = pending
        pending = nil
        result(payload)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let events = FlutterEventChannel(
      name: eventChannelName,
      binaryMessenger: messenger
    )
    events.setStreamHandler(IncomingShareStreamHandler())
  }

  static func handleOpenURL(_ url: URL) -> Bool {
    if url.scheme?.lowercased() == "andvpn" {
      push([
        "kind": "uri",
        "text": url.absoluteString,
        "source": "view",
      ])
      return true
    }
    if url.pathExtension.lowercased() == "andvpn" || url.isFileURL {
      if let text = try? String(contentsOf: url, encoding: .utf8) {
        push([
          "kind": "file",
          "text": text,
          "name": url.lastPathComponent,
          "uri": url.absoluteString,
          "source": "view",
        ])
        return true
      }
    }
    return false
  }

  static func push(_ payload: [String: Any]) {
    pending = payload
    eventSink?(payload)
  }

  fileprivate static func setSink(_ sink: FlutterEventSink?) {
    eventSink = sink
    if let pending, let sink {
      sink(pending)
    }
  }
}

private final class IncomingShareStreamHandler: NSObject, FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    IncomingShare.setSink(events)
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    IncomingShare.setSink(nil)
    return nil
  }
}
