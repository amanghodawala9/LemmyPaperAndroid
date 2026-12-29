import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../screens/image_screen.dart';
import '../theme/app_theme.dart';
import '../utils/navigation.dart';

/// Lemmy's image host scales on request, which saves most of the data.
/// Anything not served by pict-rs is returned unchanged.
String thumbnailUrl(String url, int width) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.path.startsWith('/pictrs/image/')) return url;
  return uri
      .replace(queryParameters: {'format': 'webp', 'thumbnail': '$width'})
      .toString();
}

/// A picture pasted onto the page.
class PaperImage extends StatelessWidget {
  const PaperImage({
    super.key,
    required this.url,
    this.fullUrl,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.covered = false,
    this.semanticLabel,
  });

  final String url;

  /// Opened full screen on tap. Null leaves taps to the parent.
  final String? fullUrl;
  final double? height;
  final double? width;
  final BoxFit fit;

  /// Hides sensitive pictures. They are not downloaded either.
  final bool covered;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    if (!url.startsWith('https://') && !url.startsWith('http://')) {
      return const SizedBox.shrink();
    }
    Widget blank(IconData icon, [String? label]) => Container(
      width: width,
      height: height ?? 120,
      color: paper.sunken,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: paper.inkFaint),
          if (label != null && (width ?? 200) > 100) ...[
            const SizedBox(height: 6),
            Text(label, style: context.type.bodySmall),
          ],
        ],
      ),
    );

    final image = covered
        ? blank(LucideIcons.eyeOff, 'Sensitive picture')
        : CachedNetworkImage(
            imageUrl: url,
            width: width,
            height: height,
            fit: fit,
            fadeInDuration: const Duration(milliseconds: 160),
            placeholder: (_, _) => blank(LucideIcons.image),
            errorWidget: (_, _, _) =>
                blank(LucideIcons.imageOff, 'Picture unavailable'),
          );
    return Semantics(
      image: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: fullUrl == null || covered
            ? null
            : () => pushScreen<void>(context, ImageScreen(url: fullUrl!)),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border.all(color: paper.rule, width: 0.8),
            borderRadius: BorderRadius.circular(2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: image,
          ),
        ),
      ),
    );
  }
}

/// Round portrait, or an initial when there is none.
class Portrait extends StatelessWidget {
  const Portrait({super.key, required this.name, this.url, this.size = 36});

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final initial = Center(
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: context.type.titleMedium!.copyWith(
          fontSize: size * 0.4,
          height: 1,
          color: paper.sepia,
        ),
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(shape: BoxShape.circle, color: paper.sunken),
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: paper.rule),
        ),
        child: url == null
            ? initial
            : CachedNetworkImage(
                imageUrl: thumbnailUrl(url!, 128),
                fit: BoxFit.cover,
                placeholder: (_, _) => initial,
                errorWidget: (_, _, _) => initial,
              ),
      ),
    );
  }
}
