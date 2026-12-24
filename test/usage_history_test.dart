import 'dart:io';

import 'package:andvpn_mobile/services/usage_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  UsageHistory history([String? dir]) =>
      UsageHistory(overrideDir: dir ?? '', now: () => now);
  int received(UsageHistory h, UsagePeriod p, [String id = 'a']) =>
      h.bars(id, p).fold(0, (sum, bar) => sum + bar.received);

  setUp(() => now = DateTime(2026, 12, 24, 13, 30));

  test('counts only what is new since the last reading', () {
    final h = history()..begin();
    h.record('a', received: 100, sent: 10);
    h.record('a', received: 100, sent: 10);
    h.record('a', received: 250, sent: 30);
    final hour = h.bars('a', UsagePeriod.day)[13];
    expect((hour.received, hour.sent), (250, 30));
    expect(received(h, UsagePeriod.day, 'b'), 0, reason: 'per profile');
  });

  test('a new connection, or an engine restart, starts from zero', () {
    final h = history()..begin();
    h.record('a', received: 500, sent: 0);
    h.begin();
    h.record('a', received: 700, sent: 0);
    h.record('a', received: 50, sent: 0);
    expect(received(h, UsagePeriod.day), 1250);
  });

  test('day, week, month and all time cover the right dates', () {
    final h = history();
    void on(DateTime day, int bytes) {
      now = day;
      h.begin();
      h.record('a', received: bytes, sent: 0);
    }

    on(DateTime(2026, 10, 2, 9), 1000);
    on(DateTime(2026, 11, 30, 9), 100);
    on(DateTime(2026, 12, 18, 9), 10);
    on(DateTime(2026, 12, 24, 13), 1);
    expect(received(h, UsagePeriod.day), 1);
    expect(received(h, UsagePeriod.week), 11);
    expect(received(h, UsagePeriod.month), 111);
    expect(received(h, UsagePeriod.all), 1111);
    expect(h.bars('a', UsagePeriod.week), hasLength(7));
    expect(h.bars('a', UsagePeriod.month), hasLength(30));
    expect(
        h.bars('a', UsagePeriod.all).map((b) => b.start.month), [10, 11, 12]);
  });

  test('nothing is invented before the first reading', () {
    for (final period in UsagePeriod.values) {
      expect(received(history(), period), 0);
    }
    expect(history().bars('a', UsagePeriod.all), isEmpty);
  });

  test('survives a restart of the app', () async {
    final dir = await Directory.systemTemp.createTemp('andvpn-usage');
    addTearDown(() => dir.delete(recursive: true));
    final first = history(dir.path)..begin();
    first.record('a', received: 42, sent: 7);
    await first.save();
    final second = history(dir.path);
    await second.load();
    expect(received(second, UsagePeriod.day), 42);
    expect(received(second, UsagePeriod.all), 42);
  });
}
