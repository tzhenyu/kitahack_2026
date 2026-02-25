import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/app_config.dart';
import '../models/child_profile.dart';
import '../view_models/login_view_model.dart';
import '../screens/game_summary_screen.dart';
import '../screens/chat_screen.dart';

class ParentHome extends StatefulWidget {
  const ParentHome({super.key});

  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome> {
  List<ChildProfile> _children = [];

  @override
  void initState() {
    super.initState();
    // Re-lock portrait in case storybook/vocab game left landscape active
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _loadChildren();
  }

  Future<void> _loadChildren() async {
    try {
      final auth = AuthService();
      final currentUser = auth.currentUser;
      if (currentUser != null) {
        final fs = FirestoreService();
        final children = await fs.listChildren(currentUser.uid);
        setState(() {
          _children = children;
        });
      }
    } catch (e) {
      // Silent failure - just don't load children
    }
  }

  void _openSummaryScreen(String childId, String childName) {
    final auth = AuthService();
    final parentUid = auth.currentUser?.uid ?? '';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GameSummaryScreen(
          parentUid: parentUid,
          childId: childId,
          childName: childName,
        ),
      ),
    );
  }

  void _openChatScreen(String childId) {
    final auth = AuthService();
    final parentUid = auth.currentUser?.uid ?? '';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ChatScreen(parentUid: parentUid, childId: childId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final viewModel = context.read<LoginViewModel>();
              await viewModel.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/');
              }
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Parent Dashboard',
              style: TextStyle(fontSize: 24.0, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16.0),

            // Children Summary Cards Section
            if (_children.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Children',
                    style: TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  ..._children.map((child) => _buildChildCard(child)),
                  const SizedBox(height: 24.0),
                ],
              ),

            // Quick Actions
            const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12.0),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/pin_setup'),
              child: const Text('Set Parent PIN'),
            ),
            const SizedBox(height: 8.0),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/onboarding'),
              child: const Text('Add Child Profile'),
            ),
            const SizedBox(height: 8.0),
            ElevatedButton(
              onPressed: () async {
                // persist last_mode = 'child' before navigating
                final auth = AuthService();
                final user = auth.currentUser;
                final navigator = Navigator.of(context);
                if (user != null) {
                  final fs = FirestoreService();
                  await fs.setAppConfig(
                    user.uid,
                    AppConfig(
                      lastMode: 'child',
                      isNewUser: null,
                      accountCreatedAt: null,
                    ),
                  );
                }
                navigator.pushNamed('/select_child');
              },
              child: const Text('Switch to Child Mode (select)'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build a card for each child with summary button.
  Widget _buildChildCard(ChildProfile child) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.name,
                  style: const TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  'View progress and insights',
                  style: TextStyle(fontSize: 12.0, color: Colors.grey[600]),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _openChatScreen(child.id ?? ''),
                  icon: const Icon(Icons.tune, size: 16.0),
                  label: const Text('Preferences'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(width: 8.0),
                ElevatedButton.icon(
                  onPressed: () =>
                      _openSummaryScreen(child.id ?? '', child.name),
                  icon: const Icon(Icons.assessment, size: 16.0),
                  label: const Text('Summary'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[600],
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
