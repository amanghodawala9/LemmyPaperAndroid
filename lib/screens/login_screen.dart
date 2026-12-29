import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/session_provider.dart';
import '../services/api_exception.dart';
import '../theme/app_theme.dart';
import '../utils/instance_host.dart';
import '../widgets/paper_card.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/ruled_line.dart';
import '../widgets/stamps.dart';

/// Signs in to an instance, or opens one as a guest. Shown on its own at first
/// launch ([isRoot]) and pushed when adding an account.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.isRoot = false,
    this.instance,
    this.username,
  });

  final bool isRoot;
  final String? instance;
  final String? username;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

enum _Busy { signIn, guest }

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final _instance = TextEditingController(
    text: widget.instance ?? defaultInstance,
  );
  late final _username = TextEditingController(text: widget.username);
  final _password = TextEditingController();
  final _totp = TextEditingController();

  bool _showPassword = false;

  /// Revealed once the server asks for a code.
  bool _needsTotp = false;
  _Busy? _busy;
  String? _error;

  @override
  void dispose() {
    for (final c in [_instance, _username, _password, _totp]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(_Busy kind, Future<void> Function() action) async {
    if (_busy != null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = kind;
      _error = null;
    });
    try {
      await action();
      // As the first page this screen is replaced by the app itself.
      if (mounted && !widget.isRoot) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _needsTotp |=
            e.code == 'missing_totp_token' || e.code == 'incorrect_totp_token';
        _error = e.message;
      });
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  void _signIn() {
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Enter your username and password.');
      return;
    }
    final totp = _totp.text.replaceAll(' ', '');
    _run(
      _Busy.signIn,
      () => ref
          .read(sessionProvider.notifier)
          .login(
            instance: _instance.text,
            username: _username.text.trim(),
            password: _password.text,
            totp: totp.isEmpty ? null : totp,
          ),
    );
  }

  void _guest() => _run(
    _Busy.guest,
    () => ref.read(sessionProvider.notifier).browseAsGuest(_instance.text),
  );

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final paper = context.paper;
    final idle = _busy == null;
    return PaperScaffold(
      title: widget.isRoot ? null : 'Add account',
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isRoot) ...[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('The Lemmy Paper', style: type.displayMedium),
                    ),
                    const SizedBox(height: 10),
                    RuledLine.double(color: paper.inkSoft),
                    const SizedBox(height: 24),
                  ],
                  PaperCard(
                    deckled: true,
                    seed: 3,
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _instance,
                            enabled: idle,
                            keyboardType: TextInputType.url,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Instance',
                              helperText: 'The Lemmy server you use',
                              prefixIcon: Icon(LucideIcons.globe, size: 19),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _username,
                            enabled: idle,
                            autocorrect: false,
                            autofillHints: const [
                              AutofillHints.username,
                              AutofillHints.email,
                            ],
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Username or email',
                              prefixIcon: Icon(LucideIcons.user, size: 19),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _password,
                            enabled: idle,
                            obscureText: !_showPassword,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) => _signIn(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(
                                LucideIcons.lock,
                                size: 19,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _showPassword
                                    ? 'Hide password'
                                    : 'Show password',
                                icon: Icon(
                                  _showPassword
                                      ? LucideIcons.eyeOff
                                      : LucideIcons.eye,
                                  size: 19,
                                ),
                                onPressed: () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                              ),
                            ),
                          ),
                          if (_needsTotp) ...[
                            const SizedBox(height: 16),
                            TextField(
                              controller: _totp,
                              enabled: idle,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              autofillHints: const [AutofillHints.oneTimeCode],
                              onSubmitted: (_) => _signIn(),
                              decoration: const InputDecoration(
                                labelText: 'Two-factor code',
                                prefixIcon: Icon(
                                  LucideIcons.shieldCheck,
                                  size: 19,
                                ),
                              ),
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                _error!,
                                style: type.bodyMedium!.copyWith(
                                  color: paper.stampRed,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          StampButton(
                            label: 'Sign in',
                            busy: _busy == _Busy.signIn,
                            onPressed: idle ? _signIn : null,
                          ),
                          const SizedBox(height: 10),
                          StampButton(
                            label: 'Read as a guest',
                            filled: false,
                            busy: _busy == _Busy.guest,
                            onPressed: idle ? _guest : null,
                          ),
                        ],
                      ),
                    ),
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
