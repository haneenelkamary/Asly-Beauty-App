import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import 'responsive.dart';

/// Scaffold for every screen: app bar + a body that is centered and width-limited on wide windows.
class PageScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final double maxWidth;
  final PreferredSizeWidget? bottom;

  const PageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.floatingActionButton,
    this.maxWidth = AppSizes.maxContentWidth,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions, bottom: bottom),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: ContentWrap(maxWidth: maxWidth, child: body),
      ),
    );
  }
}
