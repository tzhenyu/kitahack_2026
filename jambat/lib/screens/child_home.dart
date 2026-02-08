import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../view_models/settings_view_model.dart';

class ChildHome extends StatefulWidget {
  const ChildHome({super.key});

  @override
  State<ChildHome> createState() => _ChildHomeState();
}

class _ChildHomeState extends State<ChildHome> {
  final FirestoreService _fs = FirestoreService();
  final AuthService _auth = AuthService();
  bool _loading = true;
  String? _childId;
  List<Map<String, dynamic>> _sessions = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    _childId = args == null ? null : args['childId'] as String?;
    _loadSessions();
    _persistChildMode();
  }

  Future<void> _persistChildMode() async {
    final viewModel = context.read<SettingsViewModel>();
    await viewModel.switchToChildMode();
  }

  Future<void> _loadSessions() async {
    final user = _auth.currentUser;
    if (user == null || _childId == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final list = await _fs.fetchBufferSessions(user.uid, _childId!);
      if (!mounted) return;
      setState(() => _sessions = list);
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed to load sessions: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_childId == null ? 'Child Home' : 'Child: $_childId'),
        actions: [
          IconButton(
            tooltip: 'Switch to Parent Mode',
            icon: const Icon(Icons.switch_left),
            onPressed: () {
              Navigator.pushNamed(context, '/pin');
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_childId == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No child selected.'),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/select_child'),
                          child: const Text('Select Child'),
                        ),
                      ],
                    ),
                  )
                : (_sessions.isEmpty
                      ? const Center(child: Text('No ready sessions.'))
                      : ListView.builder(
                          itemCount: _sessions.length,
                          itemBuilder: (context, i) {
                            final s = _sessions[i];
                            return ListTile(
                              title: Text(
                                s['venue_type'] as String? ?? 'Session',
                              ),
                              subtitle: Text(s['status'] as String? ?? ''),
                            );
                          },
                        ))),
    );
  }
}
