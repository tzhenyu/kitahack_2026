import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/child_profile.dart';

class ChildSelect extends StatefulWidget {
  const ChildSelect({super.key});

  @override
  State<ChildSelect> createState() => _ChildSelectState();
}

class _ChildSelectState extends State<ChildSelect> {
  final FirestoreService _fs = FirestoreService();
  final AuthService _auth = AuthService();
  bool _loading = true;
  List<ChildProfile> _children = [];

  @override
  void initState() {
    super.initState();
    _loadChildren();
  }

  Future<void> _loadChildren() async {
    final user = _auth.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    try {
      final list = await _fs.listChildren(user.uid);
      if (!mounted) return;
      setState(() => _children = list);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load children: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Child')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _children.isEmpty
          ? Center(child: Text('No children found. Add one from Parent Home'))
          : ListView.builder(
              itemCount: _children.length,
              itemBuilder: (context, i) {
                final c = _children[i];
                return ListTile(
                  title: Text(c.name),
                  subtitle: Text(c.motherTongue ?? ''),
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/child',
                    arguments: {'childId': c.id},
                  ),
                );
              },
            ),
    );
  }
}
