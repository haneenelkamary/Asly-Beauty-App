import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Screen width classes used everywhere (same breakpoints in the navigation and in the page layouts).
enum ScreenSize { compact, medium, expanded }

class Breakpoints {
  Breakpoints._();

  static const double medium = 700;
  static const double expanded = 1100;

  static ScreenSize of(double width) {
    if (width >= expanded) return ScreenSize.expanded;
    if (width >= medium) return ScreenSize.medium;
    return ScreenSize.compact;
  }
}

/// Centers [child] and limits its width, so pages do not stretch across a wide desktop window.
class ContentWrap extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ContentWrap({super.key, required this.child, this.maxWidth = AppSizes.maxContentWidth});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Grid that adapts the number of columns to the width: tiles are at most [maxTileWidth] wide.
SliverGridDelegate productGridDelegate(double width) {
  final compact = width < Breakpoints.medium;
  return SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: compact ? 220 : 250,
    mainAxisExtent: compact ? 300 : 320,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
  );
}
