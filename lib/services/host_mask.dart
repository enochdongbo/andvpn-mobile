/// Mask host for Profiles row (desktop `maskHost` parity).
String maskHost(String host) {
  final h = host.trim();
  if (h.isEmpty) return h;
  if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(h)) {
    final parts = h.split('.');
    return '${parts[0]}.${parts[1]}.*.*';
  }
  final i = h.indexOf('.');
  if (i <= 0) return h;
  return '${h.substring(0, 1)}***${h.substring(i)}';
}
