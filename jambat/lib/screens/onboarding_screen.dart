import 'package:flutter/material.dart';
import '../models/child_profile.dart';
import '../models/app_config.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _motherTongueCtrl = TextEditingController();
  final _valuesCtrl = TextEditingController();
  final _fs = FirestoreService();
  final _auth = AuthService();
  bool _saving = false;

  Future<void> _createChild() async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Not signed in')));
      return;
    }
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Child name required')));
      return;
    }
    if (_dobCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Date of birth required')));
      return;
    }
    setState(() => _saving = true);
    final profile = ChildProfile(
      name: name,
      dob: DateTime.tryParse(_dobCtrl.text.trim()),
      motherTongue: _motherTongueCtrl.text.trim().isEmpty
          ? null
          : _motherTongueCtrl.text.trim(),
      values: _valuesCtrl.text.trim().isEmpty
          ? null
          : _valuesCtrl.text.split(',').map((s) => s.trim()).toList(),
    );
    try {
      final childId = await _fs.createChildProfile(user.uid, profile);
      // mark user as onboarded and in parent mode
      await _fs.setAppConfig(
        user.uid,
        AppConfig(lastMode: 'parent', isNewUser: false, accountCreatedAt: null),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Child created: $childId')));
      // Use pushReplacement to ensure proper navigation and fresh state
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/parent');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to create child: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Child Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pushReplacementNamed(context, '/parent'),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Child name'),
            ),
            TextField(
              controller: _dobCtrl,
              decoration: const InputDecoration(
                labelText: 'Date of Birth (YYYY-MM-DD) *',
              ),
            ),
            TextField(
              controller: _motherTongueCtrl,
              decoration: const InputDecoration(labelText: 'Mother tongue'),
            ),
            TextField(
              controller: _valuesCtrl,
              decoration: const InputDecoration(
                labelText: 'Values (comma-separated)',
              ),
            ),
            const SizedBox(height: 16),
            _saving
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _createChild,
                    child: const Text('Create Child Profile'),
                  ),
          ],
        ),
      ),
    );
  }
}
