import 'package:flutter/material.dart';

/// The Asly Beauty logo, loaded from the local assets folder (registered in pubspec.yaml).
class AppLogo extends StatelessWidget {
  final double width;

  const AppLogo({super.key, this.width = 160});

  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/images/logo.png', width: width, fit: BoxFit.contain, semanticLabel: 'Asly Beauty');
  }
}
