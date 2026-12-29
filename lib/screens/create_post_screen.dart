import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/community.dart';
import '../models/post.dart';
import '../providers/session_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/navigation.dart';
import '../widgets/markdown_editor.dart';
import '../widgets/paper_image.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/stamps.dart';
import 'community_picker_screen.dart';
import 'post_detail_screen.dart';

class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key, this.community});

  /// Preselected when started from a community.
  final Community? community;

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _url = TextEditingController();
  final _body = TextEditingController();
  final _scroll = ScrollController();
  late Community? _community = widget.community;
  bool _nsfw = false;
  bool _busy = false;
  bool _uploading = false;
  bool _missingCommunity = false;

  /// Set after an upload; the link field then holds the same address.
  String? _uploaded;

  @override
  void dispose() {
    _title.dispose();
    _url.dispose();
    _body.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickCommunity() async {
    final picked = await pushScreen<Community>(
      context,
      const CommunityPickerScreen(),
    );
    if (picked != null && mounted) {
      setState(() {
        _community = picked;
        _missingCommunity = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final XFile? file;
    try {
      // Downscaling keeps uploads under typical server limits.
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2560,
        maxHeight: 2560,
      );
    } catch (_) {
      if (mounted) showNote(context, 'Could not open the photo picker.');
      return;
    }
    if (file == null || !mounted) return;
    final (path, name) = (file.path, file.name);
    setState(() => _uploading = true);
    await runWithNote(context, ref, () async {
      final url = await ref.read(apiProvider).posts.uploadImage(path, name);
      if (!mounted) return;
      _uploaded = url;
      _url.text = url;
    });
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    setState(() => _missingCommunity = _community == null);
    if (!valid || _community == null) {
      // The fields that can fail are all near the top.
      await _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
      return;
    }
    setState(() => _busy = true);
    PostView? created;
    await runWithNote(context, ref, () async {
      String? optional(TextEditingController c) =>
          c.text.trim().isEmpty ? null : c.text.trim();
      created = await ref
          .read(apiProvider)
          .posts
          .create(
            title: _title.text.trim(),
            communityId: _community!.id,
            body: optional(_body),
            url: optional(_url),
            nsfw: _nsfw,
          );
    });
    if (!mounted) return;
    if (created case final view?) {
      // pushReplacement does not consult DraftGuard.
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PostDetailScreen(postId: view.post.id, preview: view),
        ),
      );
    } else {
      setState(() => _busy = false);
    }
  }

  static String? _checkTitle(String? value) {
    final length = value?.trim().length ?? 0;
    if (length < 3) return 'Write a title of at least 3 characters.';
    if (length > 200) return 'Titles can have at most 200 characters.';
    return null;
  }

  static String? _checkUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    final ok =
        uri != null &&
        (uri.isScheme('https') || uri.isScheme('http')) &&
        uri.host.isNotEmpty;
    return ok ? null : 'Enter a full link, starting with https://';
  }

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final community = _community;
    return DraftGuard(
      controllers: [_title, _url, _body],
      child: PaperScaffold(
        title: 'New post',
        body: SafeArea(
          child: Form(
            key: _form,
            // Not a ListView: that drops fields scrolled out of view, and a
            // dropped field is skipped by validation.
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: paper.raised,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppTheme.cornerRadius,
                      ),
                      side: BorderSide(
                        color: _missingCommunity ? paper.stampRed : paper.rule,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      enabled: !_busy,
                      onTap: _pickCommunity,
                      leading: community == null
                          ? const Icon(LucideIcons.library)
                          : Portrait(
                              name: community.title,
                              url: community.icon,
                              size: 34,
                            ),
                      title: Text(community?.title ?? 'Choose a community'),
                      subtitle: community == null
                          ? null
                          : Text(community.handle),
                      trailing: const Icon(LucideIcons.chevronRight),
                    ),
                  ),
                  if (_missingCommunity)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 5, 12, 0),
                      child: Text(
                        'Choose where to post this.',
                        style: context.type.bodySmall!.copyWith(
                          color: paper.stampRed,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _title,
                    enabled: !_busy,
                    validator: _checkTitle,
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.sentences,
                    style: context.type.titleLarge,
                    decoration: const InputDecoration(labelText: 'Title'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _url,
                    enabled: !_busy && !_uploading,
                    validator: _checkUrl,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Link or picture (optional)',
                      hintText: 'https://',
                      suffixIcon: _uploading
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              tooltip: 'Upload a picture',
                              icon: const Icon(LucideIcons.imagePlus),
                              onPressed: _busy ? null : _pickImage,
                            ),
                    ),
                  ),
                  if (_uploaded != null && _url.text == _uploaded) ...[
                    const SizedBox(height: 10),
                    PaperImage(url: thumbnailUrl(_uploaded!, 960), height: 180),
                  ],
                  const SizedBox(height: 16),
                  MarkdownEditor(
                    controller: _body,
                    label: 'Text (optional)',
                    enabled: !_busy,
                  ),
                  CheckboxListTile(
                    value: _nsfw,
                    onChanged: _busy
                        ? null
                        : (v) => setState(() => _nsfw = v ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sensitive content (NSFW)'),
                  ),
                  const SizedBox(height: 10),
                  StampButton(
                    label: 'Publish',
                    icon: LucideIcons.send,
                    busy: _busy,
                    onPressed: _uploading ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
