import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/comment.dart';
import '../models/post.dart';
import '../providers/session_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../widgets/markdown_editor.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/stamps.dart';

/// Writes a comment, or a reply when [parent] is set. Pops with the created
/// [CommentView].
class ComposeCommentScreen extends ConsumerStatefulWidget {
  const ComposeCommentScreen({super.key, required this.post, this.parent});

  final PostView post;
  final CommentView? parent;

  @override
  ConsumerState<ComposeCommentScreen> createState() =>
      _ComposeCommentScreenState();
}

class _ComposeCommentScreenState extends ConsumerState<ComposeCommentScreen> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    CommentView? created;
    await runWithNote(context, ref, () async {
      created = await ref
          .read(apiProvider)
          .comments
          .create(
            postId: widget.post.post.id,
            parentId: widget.parent?.comment.id,
            content: _text.text.trim(),
          );
    });
    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parent = widget.parent;
    final quoted = parent == null
        ? widget.post.post.name
        : excerpt(parent.comment.content);
    return DraftGuard(
      controllers: [_text],
      child: PaperScaffold(
        title: parent == null
            ? 'New comment'
            : 'Reply to ${parent.creator.title}',
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: context.paper.sepia, width: 2),
                  ),
                ),
                child: Text(
                  quoted,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.bodyMedium!.copyWith(
                    fontStyle: FontStyle.italic,
                    color: context.paper.inkSoft,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              MarkdownEditor(
                controller: _text,
                label: 'Your comment',
                autofocus: true,
                enabled: !_busy,
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder(
                valueListenable: _text,
                builder: (_, value, _) => StampButton(
                  label: parent == null ? 'Post comment' : 'Post reply',
                  icon: LucideIcons.send,
                  busy: _busy,
                  onPressed: value.text.trim().isEmpty ? null : _send,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
