/// Semver-ish helpers — mirror desktop `updateState.ts` (no new deps).

String normalizeVersion(String version) =>
    version.trim().replaceFirst(RegExp(r'^v', caseSensitive: false), '');

class _ParsedVersion {
  const _ParsedVersion(this.core, this.prerelease);
  final List<int> core;
  final List<String> prerelease;
}

_ParsedVersion? _parseVersion(String version) {
  final normalized = normalizeVersion(version).split('+').first;
  if (normalized.isEmpty) return null;
  final parts = normalized.split('-');
  final corePart = parts.first;
  final core = corePart.split('.').map((p) => int.tryParse(p)).toList();
  if (core.isEmpty || core.any((n) => n == null || n < 0)) return null;
  final prerelease = parts.length > 1
      ? parts.sublist(1).join('-').split('.').where((s) => s.isNotEmpty).toList()
      : <String>[];
  return _ParsedVersion(core.cast<int>(), prerelease);
}

/// -1 if left < right, 0 equal, 1 if left > right. Invalid → 0.
int compareVersions(String left, String right) {
  final a = _parseVersion(left);
  final b = _parseVersion(right);
  if (a == null || b == null) return 0;

  final len = a.core.length > b.core.length ? a.core.length : b.core.length;
  for (var i = 0; i < len; i++) {
    final av = i < a.core.length ? a.core[i] : 0;
    final bv = i < b.core.length ? b.core[i] : 0;
    if (av < bv) return -1;
    if (av > bv) return 1;
  }

  final aPre = a.prerelease.isNotEmpty;
  final bPre = b.prerelease.isNotEmpty;
  if (!aPre && !bPre) return 0;
  if (!aPre) return 1;
  if (!bPre) return -1;

  final preLen = a.prerelease.length > b.prerelease.length
      ? a.prerelease.length
      : b.prerelease.length;
  for (var i = 0; i < preLen; i++) {
    if (i >= a.prerelease.length) return -1;
    if (i >= b.prerelease.length) return 1;
    final cmp = _compareIdentifiers(a.prerelease[i], b.prerelease[i]);
    if (cmp != 0) return cmp;
  }
  return 0;
}

int _compareIdentifiers(String a, String b) {
  final aNum = int.tryParse(a);
  final bNum = int.tryParse(b);
  if (aNum != null && bNum != null) {
    if (aNum < bNum) return -1;
    if (aNum > bNum) return 1;
    return 0;
  }
  if (aNum != null) return -1;
  if (bNum != null) return 1;
  return a.compareTo(b);
}

bool isRemoteNewer(String remote, String installed) =>
    compareVersions(remote, installed) == 1;

bool shouldOfferUpdate(String remote, List<String> installedCandidates) {
  final remoteNorm = normalizeVersion(remote);
  final installed = installedCandidates
      .map(normalizeVersion)
      .where((v) => v.isNotEmpty)
      .toList();
  if (remoteNorm.isEmpty || installed.isEmpty) return false;
  return installed.every((c) => isRemoteNewer(remoteNorm, c));
}
