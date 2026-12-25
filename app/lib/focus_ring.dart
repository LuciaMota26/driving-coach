import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Paints the 2 logical pixel focus outline from the active theme while
/// [focusNode] has focus.
///
/// The outline is drawn inside the wrapped control by default. Set [outside]
/// to draw it around a filled button with a surface gap.
class FocusRing extends StatelessWidget {
  const FocusRing({
    super.key,
    required this.focusNode,
    required this.child,
    this.outside = false,
    this.borderRadius,
  });

  final FocusNode focusNode;
  final Widget child;
  final bool outside;
  final BorderRadius? borderRadius;

  static const double _outsideGap = 2;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: focusNode,
      child: child,
      builder: (BuildContext context, Widget? child) {
        if (!focusNode.hasFocus) {
          return child!;
        }
        final Color color = DrivingCoachThemeTokens.of(context).focusOutline;
        if (outside) {
          final double inset =
              -(DrivingCoachSpacing.focusOutlineWidth + _outsideGap);
          return Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: <Widget>[
              child!,
              Positioned(
                left: inset,
                top: inset,
                right: inset,
                bottom: inset,
                child: FocusRingIndicator(
                  color: color,
                  borderRadius: borderRadius
                      ?.add(BorderRadius.circular(-inset))
                      .resolve(Directionality.of(context)),
                ),
              ),
            ],
          );
        }
        return Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: <Widget>[
            child!,
            Positioned.fill(
              child: FocusRingIndicator(
                color: color,
                borderRadius: borderRadius,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The painted focus outline for [FocusRing].
class FocusRingIndicator extends StatelessWidget {
  const FocusRingIndicator({super.key, required this.color, this.borderRadius});

  final Color color;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final BorderSide side = BorderSide(
      color: color,
      width: DrivingCoachSpacing.focusOutlineWidth,
    );
    final ShapeBorder shape = borderRadius == null
        ? StadiumBorder(side: side)
        : RoundedRectangleBorder(borderRadius: borderRadius!, side: side);
    return IgnorePointer(
      child: DecoratedBox(decoration: ShapeDecoration(shape: shape)),
    );
  }
}
