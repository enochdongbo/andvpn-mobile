import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Top chrome marquee — same language as desktop UpdateMarquee.
class UpdateMarquee extends StatefulWidget {
  const UpdateMarquee({
    super.key,
    required this.visible,
    required this.version,
    this.isDownloading = false,
    this.progress,
    required this.onOpen,
    required this.onDismiss,
  });

  final bool visible;
  final String version;
  final bool isDownloading;
  final double? progress;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  State<UpdateMarquee> createState() => _UpdateMarqueeState();
}

class _UpdateMarqueeState extends State<UpdateMarquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scroll = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void didUpdateWidget(covariant UpdateMarquee oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (!widget.visible || reduce || widget.isDownloading) {
      _scroll.stop();
    } else if (!_scroll.isAnimating) {
      _scroll.repeat();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final text = widget.isDownloading
        ? t.updateDownloading(widget.progress)
        : t.updateMarqueeAvailable(widget.version);
    final reduce = MediaQuery.disableAnimationsOf(context);

    return Material(
      color: const Color(0xEB2563EB), // desktop rgba(37, 99, 235, 0.92)
      child: SizedBox(
        height: widget.isDownloading ? 30 : 26,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Tooltip(
                      message: t.updateMarqueeTap,
                      child: InkWell(
                        onTap: widget.isDownloading ? null : widget.onOpen,
                        child: ClipRect(
                          child: reduce || widget.isDownloading
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Text(
                                      text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _style,
                                    ),
                                  ),
                                )
                              : AnimatedBuilder(
                                  animation: _scroll,
                                  builder: (context, _) {
                                    return OverflowBox(
                                      maxWidth: double.infinity,
                                      alignment: AlignmentDirectional.centerStart,
                                      child: Transform.translate(
                                        offset: Offset(-_scroll.value * 280, 0),
                                        child: Row(
                                          children: [
                                            _chunk(text),
                                            const SizedBox(width: 48),
                                            _chunk(text),
                                            const SizedBox(width: 48),
                                            _chunk(text),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints.tightFor(width: 28, height: 26),
                    tooltip: t.updateLater,
                    onPressed: widget.isDownloading ? null : widget.onDismiss,
                    icon: const Text(
                      '×',
                      style: TextStyle(
                        color: Color(0xFFF8FAFC),
                        fontSize: 16,
                        height: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.isDownloading)
              LinearProgressIndicator(
                value: widget.progress,
                minHeight: 2,
                backgroundColor: const Color(0x6681A9FA),
                color: const Color(0xFFF8FAFC),
              ),
          ],
        ),
      ),
    );
  }

  static const _style = TextStyle(
    color: Color(0xFFF8FAFC),
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.02,
    height: 1.2,
  );

  Widget _chunk(String text) => Text(text, style: _style);
}
