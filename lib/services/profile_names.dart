import '../models/andvpn_models.dart';
import 'vpn_fallback.dart';

/// "OpenVPN", "WireGuard" and so on; "AndVPN" for a file with several types.
String typeName(AndVpnConfig config) {
  final types = config.protocolIds.toSet();
  if (types.length > 1) return 'AndVPN';
  return protocolName(types.isEmpty ? config.activeProtocol : types.first);
}

/// [name], or "name 2", "name 3"… so two rows never look the same.
String uniqueName(String name, Iterable<String> taken) {
  final used = taken.map((n) => n.trim().toLowerCase()).toSet();
  var next = name;
  for (var i = 2; used.contains(next.toLowerCase()); i++) {
    next = '$name $i';
  }
  return next;
}

/// "Imported OpenVPN" from older versions, or the server's "pool_1787…":
/// nobody typed these.
bool isOldAutoName(String name) => RegExp(
      r'^(Imported (OpenVPN|WireGuard|V2RAY|SHADOWSOCKS|TROJAN|HYSTERIA2|TUIC|SOCKS|HTTPS?)$|pool_\d)',
    ).hasMatch(name.trim());

/// The short tag beside a profile, the same as on desktop: "AND" for an AndVPN
/// account, else the type.
String typeTag(AndVpnConfig config) {
  final types = config.protocolIds.toSet();
  if (types.length > 1 || types.contains('V2RAY')) return 'AND';
  final id = types.isEmpty ? config.activeProtocol.toUpperCase() : types.first;
  return const {
        'WIREGUARD': 'WG',
        'AMNEZIAWG': 'WG+',
        'OPENVPN': 'OVPN',
        'IPSEC': 'IKE',
        'OPENCONNECT': 'OC',
        'SOFTETHER': 'SE',
      }[id] ??
      (id.length > 4 ? id.substring(0, 4) : id);
}

/// Equal for two profiles that connect with exactly the same settings.
String? contentKey(AndVpnConfig config) {
  final parts = [
    for (final p in config.protocols)
      if (p.config.trim().isNotEmpty)
        '${p.protocol.toUpperCase()}\n${p.config.trim().replaceAll('\r', '')}',
  ]..sort();
  return parts.isEmpty ? null : parts.join('\n\n');
}
