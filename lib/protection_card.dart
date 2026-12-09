import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'native.dart';

class ProtectionCard extends StatefulWidget {
  const ProtectionCard({super.key});
  @override
  State<ProtectionCard> createState() => _ProtectionCardState();
}

class _ProtectionCardState extends State<ProtectionCard>
    with WidgetsBindingObserver {
  bool roleOn = false;
  List<String> blocked = [];
  final number = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    number.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _init() async {
    final p = await SharedPreferences.getInstance();
    await Native.syncFrom(p);
    await _refresh();
  }

  Future<void> _refresh() async {
    final r = await Native.isRoleHeld();
    final l = await Native.log();
    if (!mounted) return;
    setState(() {
      roleOn = r;
      blocked = l;
    });
  }

  Future<void> _activate() async {
    final ok = await Native.requestRole();
    if (!mounted) return;
    setState(() => roleOn = ok);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Call screening was not activated (needs Android 10+)')));
    }
  }

  Future<void> _add() async {
    final n = number.text.trim();
    if (n.length < 6) return;
    await Native.addSpam(n);
    number.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Added to spam list')));
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(roleOn ? Icons.verified_user : Icons.warning_amber,
                color: roleOn ? Colors.greenAccent : Colors.orangeAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                roleOn ? 'Call screening is ACTIVE' : 'Call screening is NOT active',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ]),
          if (!roleOn) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: _activate,
                  child: const Text('Activate call protection')),
            ),
          ],
          const SizedBox(height: 16),
          const Text('Add a spam number',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: TextField(
                controller: number,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    hintText: 'Phone number', isDense: true),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(onPressed: _add, child: const Text('Add')),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            const Expanded(
              child: Text('Blocked calls',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
          ]),
          if (blocked.isEmpty)
            const Text('No calls blocked yet',
                style: TextStyle(color: Colors.white54))
          else
            ...blocked.take(8).map((e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(e, style: const TextStyle(fontSize: 12)),
                )),
        ]),
      );
}
