import 'package:flutter/material.dart';

class DetachScreen extends StatelessWidget {
  const DetachScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Error / Detached')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'An unrecoverable error occurred and the session has been detached.\n\nPlease sign out and try again, or contact support if the problem persists.',
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacementNamed(context, '/'),
              child: const Text('Return to Login'),
            ),
          ],
        ),
      ),
    );
  }
}
