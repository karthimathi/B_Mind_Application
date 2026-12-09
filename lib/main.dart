import 'native.dart';
import 'protection_card.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BMindApp());

Route fade(Widget page) => PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    );

class BMindApp extends StatelessWidget {
  const BMindApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BMind',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF6C5CE7),
        ),
        home: const Gate(),
      );
}

class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<SharedPreferences>(
        future: SharedPreferences.getInstance(),
        builder: (c, s) {
          if (!s.hasData) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          return s.data!.getString('email') == null
              ? const LoginScreen()
              : const HomeScreen();
        },
      );
}

// ---------- Effects ----------
class AnimatedBg extends StatefulWidget {
  final Widget child;
  const AnimatedBg({super.key, required this.child});
  @override
  State<AnimatedBg> createState() => _AnimatedBgState();
}

class _AnimatedBgState extends State<AnimatedBg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 8))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.lerp(Alignment.topLeft, Alignment.topRight, _c.value)!,
              end: Alignment.lerp(Alignment.bottomRight, Alignment.bottomLeft, _c.value)!,
              colors: const [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243E)],
            ),
          ),
          child: child,
        ),
        child: widget.child,
      );
}

class Glass extends StatelessWidget {
  final Widget child;
  const Glass({super.key, required this.child});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: child,
          ),
        ),
      );
}

// ---------- Login ----------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool hide = true;
  String? error;

  Future<void> _login() async {
    if (!email.text.contains('@') || pass.text.length < 6) {
      setState(() => error = 'Enter a valid email and a password of 6+ characters');
      return;
    }
    final p = await SharedPreferences.getInstance();
    await p.setString('email', email.text.trim());
    if (!mounted) return;
    Navigator.pushReplacement(context, fade(const HomeScreen()));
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
                      const Text('Smart call protection'),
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
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(error!,
                              style: const TextStyle(color: Colors.redAccent)),
                        ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: _login, child: const Text('Log in')),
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

// ---------- Home ----------
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late SharedPreferences p;
  bool ready = false;
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500))
    ..repeat(reverse: true);

  bool get contacts => p.getBool('contacts') ?? false;
  bool get blockUnknown => p.getBool('blockUnknown') ?? false;
  bool get blockSpam => p.getBool('blockSpam') ?? false;
  bool get premium => p.getBool('premium') ?? false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((v) {
      p = v;
      setState(() => ready = true);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _set(String key, bool v) async {
    await p.setBool(key, v);
    await Native.syncFrom(p);
    setState(() {});
  }

  Future<void> _contacts(bool v) async {
    if (v) {
      final s = await Permission.contacts.request();
      if (!s.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Contacts permission was not allowed')));
        return;
      }
    }
    await _set('contacts', v);
  }

  Future<void> _togglePlan() async {
    if (premium) {
      await _set('premium', false);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Upgrade to Premium'),
        content: const Text('Demo only: no payment is taken.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Upgrade')),
        ],
      ),
    );
    if (ok == true) await _set('premium', true);
  }

  Future<void> _logout() async {
    await p.remove('email');
    if (!mounted) return;
    Navigator.pushReplacement(context, fade(const LoginScreen()));
  }

  Widget _tile(IconData icon, String title, String sub, bool value,
          ValueChanged<bool> onChanged) =>
      SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
        value: value,
        onChanged: onChanged,
      );

  Widget _feature(String text, bool on) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Icon(on ? Icons.check_circle : Icons.cancel,
              size: 18, color: on ? Colors.greenAccent : Colors.white38),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final active = blockUnknown || blockSpam;
    final name = (p.getString('email') ?? '').split('@').first;
    return Scaffold(
      body: AnimatedBg(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Row(children: [
              Expanded(
                child: Text('Hello,\n$name',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: premium ? const Color(0xFFFFB300) : Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(premium ? 'PREMIUM' : 'STANDARD',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: premium ? Colors.black : Colors.white)),
              ),
              IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
            ]),
            const SizedBox(height: 24),
            Center(
              child: ScaleTransition(
                scale: Tween(begin: 0.92, end: 1.08).animate(
                    CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: active
                          ? [const Color(0xFF00E676), const Color(0xFF00B0FF)]
                          : [Colors.grey.shade700, Colors.grey.shade600],
                    ),
                    boxShadow: [
                      BoxShadow(
                          color: (active ? Colors.greenAccent : Colors.black)
                              .withValues(alpha: 0.5),
                          blurRadius: 30,
                          spreadRadius: 4),
                    ],
                  ),
                  child: Icon(active ? Icons.shield : Icons.shield_outlined,
                      size: 70, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: Text(active ? 'Protection ON' : 'Protection OFF',
                    key: ValueKey(active),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 20),
            Glass(
              child: Column(children: [
                _tile(Icons.contacts, 'Allow contacts',
                    'Your saved contacts are never blocked', contacts, _contacts),
                _tile(Icons.help_outline, 'Block unknown numbers',
                    'Blocks numbers not in your contacts', blockUnknown,
                    (v) => _set('blockUnknown', v)),
                _tile(Icons.report_gmailerrorred, 'Block spam calls',
                    premium
                        ? 'Premium: all spam calls are blocked'
                        : 'Standard: repeated spam callers only',
                    blockSpam, (v) => _set('blockSpam', v)),
              ]),
            ),
            const SizedBox(height: 16),
            const ProtectionCard(),
            const SizedBox(height: 16),
            Glass(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(premium ? 'Premium plan' : 'Standard plan',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _feature('Block repeated spam callers', true),
                _feature('Block all spam calls (unlimited)', premium),
                _feature('Priority spam database updates', premium),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: _togglePlan,
                    child: Text(premium ? 'Switch to Standard' : 'Upgrade to Premium'),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
