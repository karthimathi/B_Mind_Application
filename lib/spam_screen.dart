import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'widgets.dart';

String normalizeNumber(String n) {
  final d = n.replaceAll(RegExp(r'\D'), '');
  return d.length > 10 ? d.substring(d.length - 10) : d;
}

class SpamScreen extends StatefulWidget {
  const SpamScreen({super.key});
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

  void _add() {
    final n = normalizeNumber(ctrl.text);
    if (n.length < 6) {
      _snack('Enter a valid phone number');
      return;
    }
    col.doc(n).set({'number': n, 'createdAt': FieldValue.serverTimestamp()});
    ctrl.clear();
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
                  if (nums.isEmpty) {
                    return const Center(child: Text('No reported numbers yet'));
                  }
                  return ListView.builder(
                    itemCount: nums.length,
                    itemBuilder: (_, i) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.report, color: Colors.orangeAccent),
                        title: Text(nums[i]),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(nums[i]),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      );
}