/// Compact byte / rate labels for the Connect traffic strip (desktop parity).

String formatDataBytes(num bytes) {
  if (!bytes.isFinite || bytes < 0) return '0 B';
  if (bytes < 1024) return '${bytes.round()} B';
  if (bytes < 1024 * 1024) {
    final kb = bytes / 1024;
    return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} KB';
  }
  if (bytes < 1024 * 1024 * 1024) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(mb < 10 ? 1 : 0)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String formatRate(num bps) {
  if (!bps.isFinite || bps < 0) return '0 B/s';
  if (bps < 1024) return '${bps.round()} B/s';
  if (bps < 1024 * 1024) {
    return '${(bps / 1024).toStringAsFixed(1)} KB/s';
  }
  return '${(bps / (1024 * 1024)).toStringAsFixed(2)} MB/s';
}

/// Native traffic snapshot. [available] is false until the tunnel reports counters.
class TrafficStats {
  const TrafficStats({
    required this.rxBytes,
    required this.txBytes,
    required this.available,
    this.rxRateBps = 0,
    this.txRateBps = 0,
    this.rxTodayBytes,
    this.txTodayBytes,
    this.rxPackets,
    this.txPackets,
  });

  final int rxBytes;
  final int txBytes;
  final int rxRateBps;
  final int txRateBps;
  final int? rxTodayBytes;
  final int? txTodayBytes;
  final int? rxPackets;
  final int? txPackets;
  final bool available;

  static const zero = TrafficStats(
    rxBytes: 0,
    txBytes: 0,
    available: false,
  );

  factory TrafficStats.fromNative(Map<String, dynamic> raw) {
    int asInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return 0;
    }

    int? asOptionalNonNegativeInt(dynamic value) {
      if (value is! num) return null;
      final parsed = value.toInt();
      return parsed < 0 ? null : parsed;
    }

    return TrafficStats(
      rxBytes: asInt(raw['rxBytes']),
      txBytes: asInt(raw['txBytes']),
      rxRateBps: asInt(raw['rxRateBps']),
      txRateBps: asInt(raw['txRateBps']),
      rxTodayBytes: asOptionalNonNegativeInt(raw['rxTodayBytes']),
      txTodayBytes: asOptionalNonNegativeInt(raw['txTodayBytes']),
      rxPackets: asOptionalNonNegativeInt(raw['rxPackets']),
      txPackets: asOptionalNonNegativeInt(raw['txPackets']),
      available: raw['available'] == true,
    );
  }
}
