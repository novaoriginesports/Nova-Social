import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/fcm_service.dart';
import '../design/nova_design.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final SupabaseClient _client = Supabase.instance.client;

  bool _isSignUp = false;
  bool _hidePassword = true;
  bool _loading = false;
  bool _showSplash = true;
  bool _showAuth = false;
  late final AnimationController _glowController;

  static const _bg = NovaColors.obsidian;
  static const _violet = NovaColors.violet;
  static const _blue = NovaColors.cyan;
  static const _muted = Color(0xFFAAA5B9);

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    if (_client.auth.currentUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onContinue();
      });
    } else {
      Timer(const Duration(milliseconds: 1750), () {
        if (mounted) setState(() => _showSplash = false);
      });
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        final response = await _client.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {'display_name': _name.text.trim()},
        );
        if (response.session == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Account created. Verify your email, then sign in.')),
            );
            setState(() => _isSignUp = false);
          }
          return;
        }
      } else {
        await _client.auth.signInWithPassword(email: _email.text.trim(), password: _password.text);
      }
      try {
        await FcmService.instance.registerCurrentDevice();
      } catch (_) {
        // Push registration is optional; it must not block a successful sign-in.
      }
      if (mounted) widget.onContinue();
    } on AuthException catch (e) {
      var message = e.message;
      if (e.message.toLowerCase().contains('already registered')) {
        message = 'This email already has an account. Sign in instead.';
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Authentication failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _loading = true);
    try {
      await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.supabase.flutter://login-callback/',
      );
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google sign-in failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter your email address first.')));
      return;
    }
    try {
      await _client.auth.resetPasswordForEmail(email);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email sent. Check your inbox.')));
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          Positioned.fill(child: AnimatedBuilder(
            animation: _glowController,
            builder: (context, child) => DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.72, -0.78 + 0.12 * 0.0),
                  radius: 1.15 + _glowController.value * 0.12,
                  colors: const [Color(0xFF301064), Color(0xFF120A27), _bg],
                  stops: const [0, 0.48, 1],
                ),
              ),
            ),
          )),
          SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              switchInCurve: Curves.easeOutCubic,
              child: _showSplash
                  ? _splashView()
                  : _showAuth
                      ? _authView()
                      : _welcomeView(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _splashView() => Center(
    key: const ValueKey('splash'),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      AnimatedBuilder(
        animation: _glowController,
        builder: (context, child) => Transform.scale(
          scale: 0.94 + _glowController.value * 0.08,
          child: Container(
            width: 104, height: 104,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_blue, _violet, Color(0xFF5C2ABF)]),
              boxShadow: [BoxShadow(color: _violet.withValues(alpha: 0.35), blurRadius: 42, spreadRadius: 4)],
            ),
            child: const Icon(Icons.bolt_rounded, size: 62, color: Colors.white),
          ),
        ),
      ),
      const SizedBox(height: 28),
      const Text('NOVA', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 8, color: Colors.white)),
      const SizedBox(height: 7),
      const Text('S O C I A L', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 4, color: Color(0xFFBDA2FF))),
      const SizedBox(height: 34),
      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF9C73FF))),
    ]),
  );

  Widget _welcomeView() => LayoutBuilder(
    key: const ValueKey('welcome'),
    builder: (context, constraints) => Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          _brandMark(size: 38),
          const SizedBox(width: 10),
          const Text('NOVA SOCIAL', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 2.1)),
          const Spacer(),
          Text('01 / 01', style: TextStyle(color: Colors.white.withValues(alpha: 0.42), fontSize: 11, letterSpacing: 1.4)),
        ]),
        const Spacer(flex: 2),
        Center(
          child: AnimatedBuilder(
            animation: _glowController,
            builder: (context, child) => Container(
              width: 190, height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [const Color(0xFF8B45FF).withValues(alpha: 0.27 + _glowController.value * 0.12), const Color(0xFF4D9CFF).withValues(alpha: 0.06), Colors.transparent]),
              ),
              child: Center(child: Container(
                width: 112, height: 112,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(36),
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_blue, _violet]),
                  boxShadow: [BoxShadow(color: _violet.withValues(alpha: 0.32), blurRadius: 38)],
                ),
                child: const Icon(Icons.bolt_rounded, size: 70, color: Colors.white),
              )),
            ),
          ),
        ),
        const Spacer(flex: 2),
        const Text('Your world.\nYour people.', style: TextStyle(fontSize: 43, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -1.8)),
        const SizedBox(height: 15),
        const Text('Share moments, discover new creators, and stay close to the people who matter.', style: TextStyle(fontSize: 15, height: 1.55, color: _muted)),
        const SizedBox(height: 34),
        _primaryButton('Get started', () => setState(() { _isSignUp = true; _showAuth = true; })),
        const SizedBox(height: 13),
        OutlinedButton(
          onPressed: () => setState(() { _isSignUp = false; _showAuth = true; }),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: Colors.white.withValues(alpha: 0.22)), padding: const EdgeInsets.symmetric(vertical: 17), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
          child: const Text('I already have an account', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 18),
        TextButton(onPressed: widget.onContinue, child: const Text('Explore preview without signing in', style: TextStyle(color: Color(0xFFBDA2FF), fontSize: 12))),
        const SizedBox(height: 8),
        const Text('By continuing, you agree to our Terms of Service and Privacy Policy.', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.white38)),
      ]),
    ),
  );

  Widget _authView() => LayoutBuilder(
    key: const ValueKey('auth'),
    builder: (context, constraints) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight - 46),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IconButton(onPressed: () => setState(() => _showAuth = false), icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19)),
            const Spacer(),
            _brandMark(size: 36),
            const SizedBox(width: 9),
            const Text('NOVA SOCIAL', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.7)),
            const Spacer(),
            const SizedBox(width: 44),
          ]),
          const SizedBox(height: 34),
          Text(_isSignUp ? 'Create an\naccount.' : 'Welcome\nback.', style: const TextStyle(fontSize: 39, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
          const SizedBox(height: 10),
          Text(_isSignUp ? 'Join the NOVA community. Your next chapter starts here.' : 'Your people are one sign-in away.', style: const TextStyle(color: _muted, fontSize: 14, height: 1.5)),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(color: const Color(0xFF171323), borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white.withValues(alpha: 0.07))),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_isSignUp) ...[
                  _input(_name, 'Full name', Icons.person_outline_rounded, validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null),
                  const SizedBox(height: 13),
                ],
                _input(_email, 'Email address', Icons.mail_outline_rounded, keyboardType: TextInputType.emailAddress, validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null),
                const SizedBox(height: 13),
                TextFormField(
                  controller: _password, obscureText: _hidePassword,
                  validator: (v) => (v == null || v.length < 6) ? 'Use at least 6 characters' : null,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: _decoration('Password', Icons.lock_outline_rounded).copyWith(
                    suffixIcon: IconButton(onPressed: () => setState(() => _hidePassword = !_hidePassword), icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white54)),
                  ),
                ),
                if (_isSignUp) ...[
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _confirmPassword,
                    obscureText: _hidePassword,
                    validator: (v) => (v == null || v != _password.text) ? 'Passwords do not match' : null,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: _decoration('Confirm password', Icons.lock_reset_rounded),
                  ),
                ],
                if (!_isSignUp) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _loading ? null : _resetPassword, child: const Text('Forgot password?'))),
                const SizedBox(height: 17),
                _primaryButton(_isSignUp ? 'Create account' : 'Sign in', _loading ? null : _submit, loading: _loading),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.12))),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('OR CONTINUE WITH', style: TextStyle(color: Colors.white38, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
                  ),
                  Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.12))),
                ]),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _loading ? null : _signInWithGoogle,
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 27),
                  label: const Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 16),
                Center(child: Wrap(alignment: WrapAlignment.center, children: [
                  Text(_isSignUp ? 'Already have an account? ' : 'New to NOVA? ', style: const TextStyle(color: _muted, fontSize: 12)),
                  GestureDetector(
                    onTap: _loading ? null : () => setState(() => _isSignUp = !_isSignUp),
                    child: Text(_isSignUp ? 'Sign in' : 'Create account', style: const TextStyle(color: Color(0xFFBDA2FF), fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ])),
              ]),
            ),
          ),
          const Spacer(),
          const SizedBox(height: 24),
          const Text('SECURE EMAIL AUTHENTICATION  •  POWERED BY SUPABASE', textAlign: TextAlign.center, style: TextStyle(fontSize: 9, letterSpacing: 1.1, color: Colors.white38)),
        ]),
      ),
    ),
  );

  Widget _brandMark({double size = 40}) => Container(
    width: size, height: size,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(size * 0.3), gradient: const LinearGradient(colors: [_blue, _violet])),
    child: Icon(Icons.bolt_rounded, color: Colors.white, size: size * 0.68),
  );

  Widget _primaryButton(String label, VoidCallback? onPressed, {bool loading = false}) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [_blue, _violet]), boxShadow: [BoxShadow(color: _violet.withValues(alpha: 0.23), blurRadius: 22, offset: const Offset(0, 8))]),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(backgroundColor: Colors.transparent, disabledBackgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
      child: loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
    ),
  );

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label, labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
    prefixIcon: Icon(icon, color: Colors.white54, size: 20),
    filled: true, fillColor: const Color(0xFF0E0B17),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF8B5CFF), width: 1.4)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
  );

  Widget _input(TextEditingController controller, String label, IconData icon, {TextInputType keyboardType = TextInputType.text, String? Function(String?)? validator}) => TextFormField(
    controller: controller, keyboardType: keyboardType, validator: validator,
    style: const TextStyle(color: Colors.white, fontSize: 14),
    decoration: _decoration(label, icon),
  );
}
