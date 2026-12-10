import 'package:flutter/material.dart';
import 'native.dart';

class ProtectionCard extends StatefulWidget {
  final bool premium;
  final ValueChanged<bool> onRole;
  const ProtectionCard({super.key, required this.premium, required this.onRole});
  @override
  State<ProtectionCard> createState() => _ProtectionCardState();
}

class _ProtectionCardState extends State<ProtectionCard>
    with WidgetsBindingObserver {
  bool roleOn = false;
  int used = 0;
  List<String> blocked = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final r = await Native.isRoleHeld();
    final l = await Native.log();
    final u = await Native.usage();
    if (!mounted) return;
    setState(() {
      roleOn = r;
      blocked = l;
      used = u;
    });
    widget.onRole(r);
  }

  Future<void> _activate() async {
    final ok = await Native.requestRole();
    if (!mounted) return;
    setState(() => roleOn = ok);
    widget.onRole(ok);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Call screening was not activated (needs Android 10+)')));
    }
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
          if (!widget.premium) ...[
            const SizedBox(height: 14),
            Text('Standard: $used of $kFreeLimit spam blocks used this month',
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: (used / kFreeLimit).clamp(0.0, 1.0).toDouble(),
              minHeight: 6,
              borderRadius: BorderRadius.circular(6),
            ),
          ],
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