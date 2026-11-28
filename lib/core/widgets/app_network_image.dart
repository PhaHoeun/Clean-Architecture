import 'package:material_ui/material_ui.dart';

/// Shared network image widget with consistent placeholder, error fallback,
/// and optional clipping.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.fallbackIcon = Icons.image_not_supported_outlined,
    this.fallbackIconSize = 32,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    final bgColor = Theme.of(context).colorScheme.surfaceContainerHighest;

    Widget content;
    if (url.trim().isEmpty) {
      content = Container(
        width: width,
        height: height,
        color: bgColor,
        alignment: Alignment.center,
        child: Icon(fallbackIcon, size: fallbackIconSize),
      );
    } else {
      content = Container(
        width: width,
        height: height,
        color: bgColor,
        child: Image.network(
          url,
          width: width,
          height: height,
          fit: fit,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
          errorBuilder: (_, _, _) => Center(
            child: Icon(fallbackIcon, size: fallbackIconSize),
          ),
        ),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: content);
    }
    return content;
  }
}
