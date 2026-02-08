import 'package:flutter/material.dart';
import '../services/pin_service.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final _controller = TextEditingController();
  final _pinService = PinService();
  String _message = '';

  Future<void> _validate() async {
    final has = await _pinService.hasPin();
    if (!mounted) return;
    if (!has) {
      setState(() => _message = 'No PIN set. Please set a PIN first.');
      return;
    }
    final ok = await _pinService.validatePin(_controller.text.trim());
    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacementNamed(context, '/parent');
    } else {
      setState(() => _message = 'Incorrect PIN');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enter PIN')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(labelText: '4-digit PIN'),
            ),
            ElevatedButton(onPressed: _validate, child: const Text('Submit')),
            const SizedBox(height: 12),
            Text(_message, style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }
}
