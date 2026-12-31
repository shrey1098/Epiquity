import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../config.dart';
import '../core/api.dart';
import '../core/app_state.dart';
import '../core/ride.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/hold_ride.dart';
import 'hold_screen.dart';

/// The first screen: your thumb is your money, before anyone asks for your name.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  List<Day>? _days;

  @override
  void initState() {
    super.initState();
    niftyDays().then((days) => mounted ? setState(() => _days = days) : null);
  }

  void _open(bool newAccount) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EmailScreen(newAccount: newAccount)));

  @override
  Widget build(BuildContext context) {
    final days = _days;
    if (days == null) return const Scaffold(backgroundColor: HoldRide.waiting);
    return Scaffold(
      body: HoldRide(
        days: days,
        title: context.t('Can you hold?', 'क्या आप थाम सकते हैं?'),
        intro: context.t('You put in ₹10,000. These are real prices. Keep your thumb down to stay in. Let go to sell.',
            'आपने ₹10,000 लगाए। ये असली दाम हैं। बने रहने के लिए अँगूठा दबाए रखें। बेचने के लिए छोड़ दें।'),
        name: context.t('This was the NIFTY 50, India’s 50 largest companies', 'यह NIFTY 50 था, भारत की 50 सबसे बड़ी कंपनियाँ'),
        top: (sky) => Row(children: [
          Expanded(child: Text('Epiquity', style: Type.title.copyWith(color: textOn(sky)))),
          LanguageButton(on: sky),
        ]),
        below: Row(children: [
          Expanded(child: PrimaryButton(context.t('Sign in', 'साइन इन करें'), quiet: true, onTap: () => _open(false))),
          const SizedBox(width: 10),
          Expanded(child: PrimaryButton(context.t('Create account', 'खाता बनाएँ'), quiet: true, onTap: () => _open(true))),
        ]),
        actions: [
          PrimaryButton(context.t('Create account', 'खाता बनाएँ'), onTap: () => _open(true)),
          const SizedBox(height: 10),
          PrimaryButton(context.t('Sign in', 'साइन इन करें'), quiet: true, onTap: () => _open(false)),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class EmailScreen extends StatefulWidget {
  const EmailScreen({super.key, required this.newAccount});
  final bool newAccount;

  @override
  State<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends State<EmailScreen> {
  final _name = TextEditingController(), _email = TextEditingController(), _password = TextEditingController();
  bool _busy = false, _hidden = true, _google = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    // The Google page needs a web view, which the web build does not have
    if (!kIsWeb) {
      context.appNow.api.googleEnabled().then(
            (enabled) => mounted ? setState(() => _google = enabled) : null,
            onError: (_) => null,
          );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = context.appNow;
    final email = _email.text.trim();
    final missing = widget.newAccount && _name.text.trim().isEmpty
        ? context.appNow.hindi ? 'अपना नाम लिखें।' : 'Enter your name.'
        : !email.contains('@')
            ? context.appNow.hindi ? 'अपना पूरा ईमेल पता लिखें।' : 'Enter your full email address.'
            : _password.text.length < 8
                ? context.appNow.hindi ? 'पासवर्ड में कम से कम 8 अक्षर होने चाहिए।' : 'The password needs at least 8 characters.'
                : null;
    setState(() {
      _problem = missing;
      _busy = missing == null;
    });
    if (missing != null) return;
    try {
      final token = widget.newAccount
          ? await app.api.register(_name.text.trim(), email, _password.text)
          : await app.api.signIn(email, _password.text);
      await app.signedInWith(token);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = switch (e.status) {
          401 => app.hindi ? 'ईमेल या पासवर्ड मेल नहीं खाता।' : 'That email and password don’t match.',
          409 => app.hindi ? 'इस ईमेल से खाता पहले से है। वापस जाकर साइन इन करें।' : 'This email already has an account. Go back and sign in.',
          429 => app.hindi ? 'बहुत सारी कोशिशें हुईं। 15 मिनट बाद फिर कोशिश करें।' : 'Too many tries. Wait 15 minutes and try again.',
          0 => app.hindi ? 'Epiquity से संपर्क नहीं हो पा रहा। अपना इंटरनेट देखें।' : 'Can’t reach Epiquity. Check your connection.',
          _ => app.hindi ? 'यह नहीं हो पाया। थोड़ी देर में फिर कोशिश करें।' : 'That didn’t work. Try again in a moment.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AutofillGroup(
                child: ListView(padding: const EdgeInsets.fromLTRB(gutter, 14, gutter, 24), children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RoundButton(
                      icon: Icons.arrow_back_rounded,
                      label: context.t('Back', 'वापस'),
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Poster(widget.newAccount ? context.t('Create your account', 'अपना खाता बनाएँ') : context.t('Sign in to Epiquity', 'Epiquity में साइन इन करें')),
                  const SizedBox(height: 24),
                  if (widget.newAccount) _field(_name, context.t('Your name', 'आपका नाम'), hints: const [AutofillHints.name]),
                  _field(_email, context.t('Email', 'ईमेल'), type: TextInputType.emailAddress, hints: const [AutofillHints.email]),
                  _field(
                    _password,
                    widget.newAccount ? context.t('Password, 8 characters or more', 'पासवर्ड, कम से कम 8 अक्षर') : context.t('Password', 'पासवर्ड'),
                    password: true,
                    hints: [widget.newAccount ? AutofillHints.newPassword : AutofillHints.password],
                  ),
                  if (_problem case final problem?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Semantics(
                        liveRegion: true,
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(Icons.error_outline_rounded, size: 21, color: context.c.down),
                          const SizedBox(width: 8),
                          Expanded(child: Text(problem, style: Type.body)),
                        ]),
                      ),
                    ),
                  const SizedBox(height: 6),
                  PrimaryButton(
                    widget.newAccount ? context.t('Create account', 'खाता बनाएँ') : context.t('Sign in', 'साइन इन करें'),
                    busy: _busy,
                    onTap: _submit,
                  ),
                  if (_google) ...[
                    const SizedBox(height: 10),
                    PrimaryButton(
                      context.t('Continue with Google', 'Google से जारी रखें'),
                      quiet: true,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GoogleScreen())),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _field(TextEditingController controller, String label,
          {TextInputType? type, bool password = false, List<String>? hints}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: controller,
          style: Type.body.copyWith(color: context.c.text, fontSize: 18),
          keyboardType: type,
          obscureText: password && _hidden,
          autofillHints: hints,
          textInputAction: password ? TextInputAction.done : TextInputAction.next,
          onSubmitted: password ? (_) => _submit() : null,
          decoration: fieldLook(context, label).copyWith(
            suffixIcon: !password
                ? null
                : IconButton(
                    tooltip: _hidden ? context.t('Show password', 'पासवर्ड दिखाएँ') : context.t('Hide password', 'पासवर्ड छिपाएँ'),
                    icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: context.c.muted),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  ),
          ),
        ),
      );
}

InputDecoration fieldLook(BuildContext context, String label) => InputDecoration(
      labelText: label,
      labelStyle: Type.body.copyWith(color: context.c.muted),
      filled: true,
      fillColor: context.c.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: context.c.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: context.c.text, width: 2)),
    );

/// Google sign-in on the backend's own page. The last page is the JSON with the token.
class GoogleScreen extends StatefulWidget {
  const GoogleScreen({super.key});

  @override
  State<GoogleScreen> createState() => _GoogleScreenState();
}

class _GoogleScreenState extends State<GoogleScreen> {
  late final _web = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setUserAgent('random')
    ..setNavigationDelegate(NavigationDelegate(onPageFinished: _finished))
    ..loadRequest(Uri.parse('$apiUrl/api/register/google'));

  Future<void> _finished(String url) async {
    if (!url.startsWith('$apiUrl/api/register/google/callback')) return;
    final app = context.appNow;
    try {
      // Android returns the text as a JSON string, iOS returns the text itself
      dynamic result = await _web.runJavaScriptReturningResult('document.body.innerText');
      while (result is String) {
        result = jsonDecode(result);
      }
      final token = result['apiToken'] as String;
      await app.signedInWith(token);
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop();
      showProblem(context, const ApiException(500, null));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: context.c.ground, title: Text('Google', style: Type.heading.copyWith(color: context.c.text))),
        body: WebViewWidget(controller: _web),
      );
}
