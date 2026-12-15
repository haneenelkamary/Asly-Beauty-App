import 'package:flutter/material.dart';

/// Product picture with proper fallbacks: nothing to show, still loading, or the image failed to load
/// (broken link, blocked by the browser, offline). The fallback is the faint Asly logo, never a fake photo.
class ProductImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;

  const ProductImage({super.key, required this.url, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final address = url;
    if (address == null) return const _ImageFallback();
    return Image.network(
      address,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        final total = progress.expectedTotalBytes;
        return Stack(
          fit: StackFit.expand,
          children: [
            const _ImageFallback(),
            Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  value: total == null ? null : progress.cumulativeBytesLoaded / total,
                ),
              ),
            ),
          ],
        );
      },
      errorBuilder: (context, error, stackTrace) => const _ImageFallback(),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.45,
          child: Opacity(opacity: 0.35, child: Image.asset('assets/images/logo.png', fit: BoxFit.contain)),
        ),
      ),
    );
  }
}
