import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'native.dart';
import 'widgets.dart';

String normalizeNumber(String n) {
  final d = n.replaceAll(RegExp(r'\D'), '');
  return d.length > 10 ? d.substring(d.length - 10) : d;
}

class SpamScreen extends StatefulWidget {
  final bool premium;
  const SpamScreen({super.key, required this.premium});
  @override
  State<SpamScreen> createState() => _SpamScreenState();
}

class _SpamScreenState extends State<SpamScreen> {
  final ctrl = TextEditingController();
  late final CollectionReference<Map<String, dynamic>> col = FirebaseFirestore
      .instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid)
      .collection('spam');

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _snack(String t) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(t)));

  void _limitDialog() => showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Report limit reached'),
          content: Text(
              'The Standard plan allows up to $kMaxReports reported numbers. Delete one to add another, or use Premium for unlimited reports.'),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
          ],
        ),
      );

  // Adds one report to the shared community list (one report per person per number).
  void _reportToCommunity(String n) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseFirestore.instance;
    final ref = db.collection('spamDB').doc(n);
    final batch = db.batch();
    batch.set(ref, {'count': FieldValue.increment(1)}, SetOptions(merge: true));
    batch.set(ref.collection('reporters').doc(uid),
        {'t': FieldValue.serverTimestamp()});
    batch.commit().catchError((_) {});
  }

  Future<void> _add() async {
    final n = normalizeNumber(ctrl.text);
    if (n.length < 6) {
      _snack('Enter a valid phone number');
      return;
    }
    if (!widget.premium) {
      try {
        final snap = await col.get();
        if (snap.size >= kMaxReports && !snap.docs.any((d) => d.id == n)) {
          if (mounted) _limitDialog();
          return;
        }
      } catch (_) {}
    }
    col.doc(n).set({'number': n, 'createdAt': FieldValue.serverTimestamp()});
    _reportToCommunity(n);
    ctrl.clear();
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    _snack('Reported as spam');
  }

  void _delete(String id) {
    col.doc(id).delete();
    _snack('Removed from your spam list');
  }

  @override
  Widget build(BuildContext context) => BMScaffold(
        title: 'My spam numbers',
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Glass(
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        hintText: 'Phone number', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _add, child: const Text('Report')),
              ]),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: col.snapshots(),
                builder: (c, s) {
                  if (s.hasError) {
                    return const Center(child: Text('Could not load your list'));
                  }
                  if (!s.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final nums = s.data!.docs.map((d) => d.id).toList()..sort();
                  return Column(children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.premium
                            ? '${nums.length} reported numbers'
                            : '${nums.length} of $kMaxReports reports used',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: nums.isEmpty
                          ? const Center(child: Text('No reported numbers yet'))
                          : ListView.builder(
                              itemCount: nums.length,
                              itemBuilder: (_, i) => Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ListTile(
                                  leading: const Icon(Icons.report,
                                      color: Colors.orangeAccent),
                                  title: Text(nums[i]),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _delete(nums[i]),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ]);
                },
              ),
            ),
          ]),
        ),
      );
}
