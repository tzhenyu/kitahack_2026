import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/app_config.dart';

class ParentHome extends StatelessWidget {
  const ParentHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parent Home')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Parent dashboard placeholder'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/pin_setup'),
              child: const Text('Set Parent PIN'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/onboarding'),
              child: const Text('Add Child Profile'),
            ),
            const SizedBox(height: 8),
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
}
