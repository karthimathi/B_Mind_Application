import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'info_screens.dart';
import 'widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool register = false, hide = true, busy = false, agree = false;
  String? error, info;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  String _msg(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address is not valid';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password';
      case 'email-already-in-use':
        return 'This email is already registered. Please log in';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'network-request-failed':
        return 'No internet connection';
      case 'too-many-requests':
        return 'Too many attempts. Try again later';
      default:
        return e.message ?? 'Something went wrong';
    }
  }

  Future<void> _submit() async {
    final mail = email.text.trim();
    if (!mail.contains('@') || pass.text.length < 6) {
      setState(() {
        error = 'Enter a valid email and a password of 6+ characters';
        info = null;
      });
      return;
    }
    if (register && !agree) {
      setState(() {
        error = 'Please accept the Terms and Conditions';
        info = null;
      });
      return;
    }
    setState(() {
      busy = true;
      error = null;
      info = null;
    });
    try {
      if (register) {
        await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: mail, password: pass.text);
      } else {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: mail, password: pass.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = _msg(e));
    } catch (_) {
      if (mounted) setState(() => error = 'Something went wrong. Please try again');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _reset() async {
    final mail = email.text.trim();
    if (!mail.contains('@')) {
      setState(() {
        error = 'Type your email first, then tap Forgot password';
        info = null;
      });
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: mail);
      if (mounted) {
        setState(() {
          info = 'Password reset email sent. Check your inbox';
          error = null;
        });
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          error = _msg(e);
          info = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AnimatedBg(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, child) => Opacity(
                    opacity: v,
                    child: Transform.translate(
                        offset: Offset(0, 40 * (1 - v)), child: child),
                  ),
                  child: Glass(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.shield, size: 64, color: Color(0xFF8E7CFF)),
                      const SizedBox(height: 8),
                      const Text('BMind',
                          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                      Text(register ? 'Create your account' : 'Welcome back'),
                      const SizedBox(height: 24),
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            labelText: 'Email', prefixIcon: Icon(Icons.email)),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: pass,
                        obscureText: hide,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(hide ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => hide = !hide),
                          ),
                        ),
                      ),
                      if (register)
                        Row(children: [
                          Checkbox(
                              value: agree,
                              onChanged: (v) => setState(() => agree = v ?? false)),
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  Navigator.push(context, fade(const TermsScreen())),
                              child: const Text('I agree to the Terms and Conditions',
                                  style: TextStyle(
                                      decoration: TextDecoration.underline)),
                            ),
                          ),
                        ]),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(error!,
                              style: const TextStyle(color: Colors.redAccent)),
                        ),
                      if (info != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(info!,
                              style: const TextStyle(color: Colors.greenAccent)),
                        ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: busy ? null : _submit,
                          child: busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : Text(register ? 'Create account' : 'Log in'),
                        ),
                      ),
                      if (!register)
                        TextButton(
                            onPressed: _reset, child: const Text('Forgot password?')),
                      TextButton(
                        onPressed: () => setState(() {
                          register = !register;
                          error = null;
                          info = null;
                        }),
                        child: Text(register
                            ? 'Already have an account? Log in'
                            : 'New here? Create an account'),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}