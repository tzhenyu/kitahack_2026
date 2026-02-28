import 'package:flutter/material.dart';
import '../models/child_profile.dart';
import '../models/app_config.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class OnboardingScreen extends StatefulWidget {
  final bool asDialog;
  const OnboardingScreen({super.key, this.asDialog = false});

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
      if (widget.asDialog) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushReplacementNamed('/parent');
      } else {
        Navigator.pushReplacementNamed(context, '/parent');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to create child: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(labelText: 'Child name'),
        ),
        TextField(
          controller: _dobCtrl,
          readOnly: true,
          decoration: const InputDecoration(
            labelText: 'Date of Birth (YYYY-MM-DD) *',
            hintText: 'Tap to pick a date',
          ),
          onTap: () async {
            final now = DateTime.now();
            final initialDate = DateTime(now.year - 3, now.month, now.day);
            final firstDate = DateTime(2000);
            final lastDate = now;
            final picked = await showDatePicker(
              context: context,
              initialDate: initialDate,
              firstDate: firstDate,
              lastDate: lastDate,
            );
            if (picked != null) {
              final y = picked.year.toString().padLeft(4, '0');
              final m = picked.month.toString().padLeft(2, '0');
              final d = picked.day.toString().padLeft(2, '0');
              _dobCtrl.text = '$y-$m-$d';
            }
          },
        ),
        const SizedBox(height: 16),
        if (_saving)
          const Center(child: CircularProgressIndicator())
        else
          ElevatedButton(
            onPressed: _createChild,
            child: const Text('Create Child Profile'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.asDialog) {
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
          child: _buildForm(context),
        ),
      );
    }

    // Dialog mode
    return WillPopScope(
      onWillPop: () async => !_saving,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Add Child Profile',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: _saving ? null : () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildForm(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
