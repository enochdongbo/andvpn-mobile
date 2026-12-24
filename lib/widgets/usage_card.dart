import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../services/traffic_format.dart';
import '../services/usage_history.dart';

/// Data used by one profile, for a chosen period, with a small bar chart.
class UsageCard extends StatefulWidget {
  const UsageCard({
    super.key,
    required this.history,
    required this.profileId,
    this.live,
    this.duration,
  });

  final UsageHistory history;
  final String profileId;

  /// The running connection, when there is one that reports its totals.
  final TrafficStats? live;
  final String? duration;

  @override
  State<UsageCard> createState() => _UsageCardState();
}

class _UsageCardState extends State<UsageCard> {
  UsagePeriod _period = UsagePeriod.day;
  int? _selected;

  static const _chartHeight = 84.0;

  // Checked for contrast and colour blindness on the light and dark cards.
  static ({Color received, Color sent}) _colors(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? (received: const Color(0xFF3B82F6), sent: const Color(0xFFD95926))
          : (received: const Color(0xFF2563EB), sent: const Color(0xFFEB6834));

  String _name(AppLocalizations t, UsagePeriod period) => switch (period) {
        UsagePeriod.day => t.usageToday,
        UsagePeriod.week => t.usageWeek,
        UsagePeriod.month => t.usageMonth,
        UsagePeriod.all => t.usageAll,
      };

  String _label(BuildContext context, UsageBar bar, int count) {
    final locale = Localizations.localeOf(context).languageCode;
    return switch (_period) {
      UsagePeriod.day => '${bar.start.hour.toString().padLeft(2, '0')}:00',
      UsagePeriod.week => DateFormat.E(locale).format(bar.start),
      UsagePeriod.month => DateFormat.MMMd(locale).format(bar.start),
      UsagePeriod.all => count > 1 && bar.start.month == 1 && _isYearly(count)
          ? '${bar.start.year}'
          : DateFormat.yMMM(locale).format(bar.start),
    };
  }

  bool _isYearly(int count) {
    final bars = widget.history.bars(widget.profileId, UsagePeriod.all);
    return bars.length > 1 &&
        bars[1].start.year != bars[0].start.year &&
        bars.every((b) => b.start.month == 1);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.history,
      builder: (context, _) => _card(context),
    );
  }

  Widget _card(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final colors = _colors(context);
    final bars = widget.history.bars(widget.profileId, _period);
    final hasData = bars.any((bar) => bar.total > 0);
    final selected =
        _selected != null && _selected! < bars.length ? bars[_selected!] : null;
    int sum(int Function(UsageBar) pick) =>
        selected != null ? pick(selected) : bars.fold(0, (a, b) => a + pick(b));
    final live = widget.live;

    return Container(
      key: const ValueKey('usage-card'),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.homeTraffic,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              DropdownButton<UsagePeriod>(
                key: const ValueKey('usage-period'),
                value: _period,
                alignment: AlignmentDirectional.centerEnd,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(12),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                items: [
                  for (final period in UsagePeriod.values)
                    DropdownMenuItem(
                      value: period,
                      child: Text(_name(t, period)),
                    ),
                ],
                onChanged: (period) => setState(() {
                  _period = period ?? _period;
                  _selected = null;
                }),
              ),
            ],
          ),
          if (!hasData)
            SizedBox(
              height: _chartHeight,
              child: Center(
                child: Text(
                  t.usageEmpty,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _Total(
                    color: colors.received,
                    label: t.connectReceived,
                    value: formatDataBytes(sum((b) => b.received)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Total(
                    color: colors.sent,
                    label: t.connectSent,
                    value: formatDataBytes(sum((b) => b.sent)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _chart(context, bars, colors.received, colors.sent),
            const SizedBox(height: 4),
            _axis(context, bars, selected),
          ],
          if (live != null && live.available) ...[
            const Divider(height: 20),
            Text(
              '${t.connectSession}: ${t.connectReceived} ${formatDataBytes(live.rxBytes)}'
              ' · ${t.connectSent} ${formatDataBytes(live.txBytes)}'
              '${widget.duration == null ? '' : ' · ${widget.duration}'}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chart(
    BuildContext context,
    List<UsageBar> bars,
    Color received,
    Color sent,
  ) {
    final highest = bars.fold(0, (a, b) => math.max(a, b.total));
    return Container(
      height: _chartHeight,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, bar) in bars.indexed)
            Expanded(
              child: Semantics(
                button: true,
                label: '${_label(context, bar, bars.length)}: '
                    '${formatDataBytes(bar.received)} / '
                    '${formatDataBytes(bar.sent)}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(
                    () => _selected = _selected == index ? null : index,
                  ),
                  child: Opacity(
                    opacity: _selected == null || _selected == index ? 1 : 0.35,
                    child: _bar(bar, highest, received, sent),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bar(UsageBar bar, int highest, Color received, Color sent) {
    if (bar.total == 0) return const SizedBox.expand();
    // Anything used stays visible, however small beside the highest bar.
    const room = _chartHeight - 2;
    final height = math.max(3.0, room * bar.total / highest);
    final split = bar.received > 0 && bar.sent > 0 && height >= 8;
    final top = split
        ? ((height - 2) * bar.sent / bar.total).clamp(2.0, height - 4)
        : 0.0;
    BoxDecoration fill(Color color, {required bool rounded}) => BoxDecoration(
          color: color,
          borderRadius: rounded
              ? const BorderRadius.vertical(top: Radius.circular(3))
              : null,
        );
    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        widthFactor: 0.72,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (split) ...[
                  Container(height: top, decoration: fill(sent, rounded: true)),
                  const SizedBox(height: 2),
                ],
                Container(
                  height: split ? height - top - 2 : height,
                  decoration: fill(
                    split || bar.received >= bar.sent ? received : sent,
                    rounded: !split,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _axis(BuildContext context, List<UsageBar> bars, UsageBar? selected) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        );
    if (selected != null) {
      return Text(
        _label(context, selected, bars.length),
        textAlign: TextAlign.center,
        style: style?.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      );
    }
    if (_period == UsagePeriod.week || bars.length == 1) {
      return Row(
        children: [
          for (final bar in bars)
            Expanded(
              child: Text(
                _label(context, bar, bars.length),
                textAlign: TextAlign.center,
                maxLines: 1,
                style: style,
              ),
            ),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(_label(context, bars.first, bars.length), style: style),
        if (bars.length > 4)
          Text(
            _label(context, bars[bars.length ~/ 2], bars.length),
            style: style,
          ),
        Text(_label(context, bars.last, bars.length), style: style),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.color, required this.label, required this.value});

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
