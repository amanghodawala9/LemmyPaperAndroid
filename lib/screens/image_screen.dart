import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/navigation.dart';
import '../widgets/notices.dart';
import '../widgets/paper_scaffold.dart';

/// A picture on its own page, with pinch to zoom.
class ImageScreen extends StatelessWidget {
  const ImageScreen({super.key, required this.url});
  final String url;

  @override
  Widget build(BuildContext context) => PaperScaffold(
    title: 'Picture',
    actions: [
      IconButton(
        tooltip: 'Open in browser',
        icon: const Icon(LucideIcons.externalLink),
        onPressed: () => openLink(context, url),
      ),
    ],
    body: InteractiveViewer(
      maxScale: 6,
      child: SizedBox.expand(
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          placeholder: (_, _) => const InkLoader(),
          errorWidget: (_, _, _) => const NoticeCard(
            icon: LucideIcons.imageOff,
            title: 'Picture unavailable',
          ),
        ),
      ),
    ),
  );
}
