import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_screen.dart';
import 'info_screens.dart';
import 'native.dart';
import 'protection_card.dart';
import 'spam_screen.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const BMindApp());
}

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
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (c, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return s.data == null ? const AuthScreen() : const HomeScreen();
        },
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late SharedPreferences p;
  bool ready = false, roleOn = false;
  StreamSubscription? _planSub, _spamSub;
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
      _listen();
      Native.syncFrom(p);
      if (mounted) setState(() => ready = true);
    });
  }

  void _listen() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc = FirebaseFirestore.instance.collection('users').doc(uid);
    _planSub = doc.snapshots().listen((d) {
      p.setBool('premium', d.data()?['premium'] == true);
      Native.syncFrom(p);
      if (mounted) setState(() {});
    }, onError: (_) {});
    _spamSub = doc.collection('spam').snapshots().listen((q) {
      Native.setSpam(q.docs.map((e) => e.id).toList());
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _planSub?.cancel();
    _spamSub?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _set(String key, bool v) async {
    await p.setBool(key, v);
    await Native.syncFrom(p);
    if (mounted) setState(() {});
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

  void _unknownChanged(bool v) {
    if (premium) {
      _set('blockUnknown', v);
    } else {
      _upsell();
    }
  }

  void _upsell() => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Premium feature'),
          content: const Text(
              'Premium (₹11 per month) gives unlimited spam blocking, unknown and private number blocking, repeated caller blocking and no ads.\n\nSubscriptions will start after BMind is published on Google Play.'),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
          ],
        ),
      );

  Future<void> _logout() async {
    for (final k in ['contacts', 'blockUnknown', 'blockSpam', 'premium']) {
      await p.setBool(k, false);
    }
    await Native.syncFrom(p);
    await Native.setSpam([]);
    await FirebaseAuth.instance.signOut();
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
    final active = roleOn && (blockSpam || (premium && blockUnknown));
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    return Scaffold(
      body: AnimatedBg(
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Row(children: [
              Expanded(
                child: Text('Hello,\n${email.split('@').first}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              Container(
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
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'help') Navigator.push(context, fade(const HelpScreen()));
                  if (v == 'terms') Navigator.push(context, fade(const TermsScreen()));
                  if (v == 'out') _logout();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'help', child: Text('Help')),
                  PopupMenuItem(value: 'terms', child: Text('Terms and Conditions')),
                  PopupMenuItem(value: 'out', child: Text('Log out')),
                ],
              ),
            ]),
            const SizedBox(height: 20),
            Center(
              child: ScaleTransition(
                scale: Tween(begin: 0.92, end: 1.08).animate(
                    CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 130,
                  height: 130,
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
                      size: 64, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: Text(active ? 'Protection ON' : 'Protection OFF',
                    key: ValueKey(active),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 20),
            ProtectionCard(
              premium: premium,
              onRole: (r) {
                if (mounted && r != roleOn) setState(() => roleOn = r);
              },
            ),
            const SizedBox(height: 16),
            Glass(
              child: Column(children: [
                _tile(Icons.contacts, 'Allow contacts',
                    'Your saved contacts are never blocked', contacts, _contacts),
                _tile(
                    Icons.help_outline,
                    'Block unknown numbers',
                    premium ? 'Blocks private and unsaved numbers' : 'Premium feature',
                    premium && blockUnknown,
                    _unknownChanged),
                _tile(
                    Icons.report_gmailerrorred,
                    'Block spam calls',
                    premium
                        ? 'Premium: unlimited blocking'
                        : 'Standard: up to $kFreeLimit blocks per month',
                    blockSpam,
                    (v) => _set('blockSpam', v)),
                ListTile(
                  leading: const Icon(Icons.list_alt),
                  title: const Text('My spam numbers'),
                  subtitle: const Text('Add or delete numbers you reported',
                      style: TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, fade(const SpamScreen())),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Glass(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(premium ? 'Premium plan' : 'Standard plan',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _feature('Block reported spam numbers (limited per month)', true),
                _feature('Unlimited spam blocking', premium),
                _feature('Block unknown and private numbers', premium),
                _feature('Block repeated callers', premium),
                _feature('No advertisements', premium),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: premium ? null : _upsell,
                    child: Text(premium
                        ? 'You are on Premium'
                        : 'Upgrade to Premium  ₹11/month'),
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