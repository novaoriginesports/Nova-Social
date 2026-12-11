import 'package:flutter/material.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.onContinue});
  final VoidCallback onContinue;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSignUp = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 82,
                    width: 82,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(25),
                      gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)]),
                    ),
                    child: const Icon(Icons.bubble_chart_rounded, size: 48, color: Colors.white),
                  ),
                  const SizedBox(height: 25),
                  const Text('NOVA SOCIAL', textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  const SizedBox(height: 8),
                  Text(_isSignUp ? 'Create your account and join the community.' : 'Connect with people. Share your world.',
                      textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                  const SizedBox(height: 34),
                  if (_isSignUp) ...[
                    _field(_name, 'Full name', Icons.person_outline, validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null),
                    const SizedBox(height: 14),
                  ],
                  _field(_email, 'Email address', Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email address' : null),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    obscureText: _hidePassword,
                    validator: (v) => (v == null || v.length < 6) ? 'Use at least 6 characters' : null,
                    decoration: InputDecoration(
                      labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _hidePassword = !_hidePassword),
                        icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                      filled: true, fillColor: const Color(0xFF151827),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: () {
                      if (_formKey.currentState?.validate() ?? false) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Authentication backend is not connected yet. This is a UI preview.')),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 17),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                    child: Text(_isSignUp ? 'Create account' : 'Sign in', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 15),
                  TextButton(
                    onPressed: () => setState(() => _isSignUp = !_isSignUp),
                    child: Text(_isSignUp ? 'Already have an account? Sign in' : 'New to NOVA? Create an account'),
                  ),
                  const SizedBox(height: 22),
                  OutlinedButton.icon(
                    onPressed: widget.onContinue,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Preview app without signing in'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                  ),
                  const SizedBox(height: 14),
                  const Text('Sign-in and account creation require a backend connection.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white38)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon,
      {TextInputType keyboardType = TextInputType.text, String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label, prefixIcon: Icon(icon), filled: true,
        fillColor: const Color(0xFF151827),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      ),
    );
  }
}
