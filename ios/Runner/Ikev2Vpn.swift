import Foundation
import NetworkExtension
import Security

/// IKEv2 through the VPN client built into iOS. Needs the Personal VPN
/// capability, but no engine of our own.
enum Ikev2Vpn {
  struct Profile: Equatable {
    let address: String
    let remoteIdentifier: String
    let localIdentifier: String
    let sharedSecret: String
  }

  static var connection: NEVPNConnection { NEVPNManager.shared().connection }

  static func prepare(config: String, completion: @escaping (Error?) -> Void) {
    guard let profile = parse(config) else {
      completion(failure("Import a complete IKEv2 profile from your AndVPN account."))
      return
    }
    guard let secret = store(profile.sharedSecret) else {
      completion(failure("The IKEv2 key could not be stored safely."))
      return
    }
    let manager = NEVPNManager.shared()
    manager.loadFromPreferences { error in
      if let error {
        completion(error)
        return
      }
      let ikev2 = NEVPNProtocolIKEv2()
      ikev2.serverAddress = profile.address
      ikev2.remoteIdentifier = profile.remoteIdentifier
      ikev2.localIdentifier = profile.localIdentifier
      ikev2.authenticationMethod = .sharedSecret
      ikev2.sharedSecretReference = secret
      ikev2.useExtendedAuthentication = false
      ikev2.enablePFS = true
      ikev2.deadPeerDetectionRate = .medium
      for security in [
        ikev2.ikeSecurityAssociationParameters, ikev2.childSecurityAssociationParameters,
      ] {
        security.encryptionAlgorithm = .algorithmAES256GCM
        security.integrityAlgorithm = .SHA256
        security.diffieHellmanGroup = .group14
      }
      manager.protocolConfiguration = ikev2
      manager.localizedDescription = "AndVPN IKEv2"
      manager.isEnabled = true
      manager.saveToPreferences { error in
        if let error {
          completion(error)
          return
        }
        // iOS refuses to start a profile that was not read back after saving.
        manager.loadFromPreferences(completionHandler: completion)
      }
    }
  }

  /// Reads the Apple profile the AndVPN site makes; it may be signed.
  static func parse(_ config: String) -> Profile? {
    var text = config
    if text.contains("-----BEGIN") {
      let body = text.split(separator: "\n").filter { !$0.hasPrefix("-----") }.joined()
      guard let data = Data(base64Encoded: body, options: .ignoreUnknownCharacters) else {
        return nil
      }
      text = String(decoding: data, as: UTF8.self)
    }
    guard let start = text.range(of: "<?xml"), let end = text.range(of: "</plist>"),
      start.lowerBound < end.upperBound,
      let plist = try? PropertyListSerialization.propertyList(
        from: Data(text[start.lowerBound..<end.upperBound].utf8), format: nil),
      let payloads = (plist as? [String: Any])?["PayloadContent"] as? [[String: Any]],
      let fields = payloads.compactMap({ $0["IKEv2"] as? [String: Any] }).first,
      let address = fields["RemoteAddress"] as? String, !address.isEmpty,
      let secret = fields["SharedSecret"] as? String, !secret.isEmpty
    else { return nil }
    return Profile(
      address: address,
      remoteIdentifier: fields["RemoteIdentifier"] as? String ?? address,
      localIdentifier: fields["LocalIdentifier"] as? String ?? "",
      sharedSecret: secret)
  }

  private static func store(_ secret: String) -> Data? {
    let item: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: "com.andgroupco.andvpn.ikev2",
      kSecAttrAccount: "shared-secret",
    ]
    SecItemDelete(item as CFDictionary)
    var add = item
    add[kSecValueData] = Data(secret.utf8)
    add[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    add[kSecReturnPersistentRef] = true
    var result: CFTypeRef?
    guard SecItemAdd(add as CFDictionary, &result) == errSecSuccess else { return nil }
    return result as? Data
  }

  private static func failure(_ message: String) -> NSError {
    NSError(
      domain: "com.andgroupco.andvpn", code: 2,
      userInfo: [NSLocalizedDescriptionKey: message])
  }
}
