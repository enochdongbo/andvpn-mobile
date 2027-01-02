import 'package:flutter/material.dart';

/// How the Connect screen sits on each screen.
///
/// Phones keep one column, and two when turned sideways. Tablets get larger
/// controls: one centred column when upright, two columns when sideways.
class HomeLayout extends StatelessWidget {
  const HomeLayout({
    super.key,
    required this.header,
    required this.connect,
    required this.details,
  });

  final Widget header;

  /// Built with the size to draw the round button at (1 is the phone size).
  final Widget Function(double buttonScale) connect;
  final Widget details;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final tablet = box.maxWidth >= 600 && box.maxHeight >= 700;
        return tablet ? _tablet(box) : _phone(box);
      },
    );
  }

  Widget _page(BoxConstraints box, double side, List<Widget> children) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(side, 8, side, 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight - 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: children,
        ),
      ),
    );
  }

  Widget _columns(double scale, double gap) {
    return Row(
      children: [
        Expanded(child: connect(scale)),
        SizedBox(width: gap),
        Expanded(child: details),
      ],
    );
  }

  Widget _phone(BoxConstraints box) {
    final wide = box.maxWidth >= 640;
    final side = box.maxWidth >= 900 ? 40.0 : 16.0;
    return _page(box, side, [
      header,
      Padding(
        padding: EdgeInsets.symmetric(vertical: wide ? 16 : 20),
        child: wide ? _columns(1, side + 8) : connect(1),
      ),
      if (wide) const SizedBox(height: 40) else details,
    ]);
  }

  Widget _tablet(BoxConstraints box) {
    final sideways = box.maxWidth >= 900 && box.maxWidth > box.maxHeight;
    final width = sideways ? 1120.0 : 600.0;
    Widget centred(Widget child) => Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: child,
      ),
    );
    return _page(box, 32, [
      header,
      centred(
        MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.15,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: sideways
                ? _columns(1.35, 48)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      connect(1.4),
                      const SizedBox(height: 40),
                      details,
                    ],
                  ),
          ),
        ),
      ),
      // Balances the title bar, so the block sits in the middle.
      const SizedBox(height: 48),
    ]);
  }
}
