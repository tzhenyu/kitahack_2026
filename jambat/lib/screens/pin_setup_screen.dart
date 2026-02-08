import 'package:flutter/material.dart';
import '../services/pin_service.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  final _pinService = PinService();
  String _message = '';
  bool _saving = false;

  Future<void> _savePin() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();
    if (pin.length != 4 || confirm.length != 4) {
      setState(() => _message = 'PIN must be 4 digits');
      return;
    }
    if (pin != confirm) {
      setState(() => _message = 'PINs do not match');
      return;
    }
    setState(() => _saving = true);
    await _pinService.setPin(pin);
    setState(() {
      _saving = false;
      _message = 'PIN saved';
    });
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set Parent PIN')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(labelText: 'Enter 4-digit PIN'),
            ),
            TextField(
              controller: _confirmController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              decoration: const InputDecoration(labelText: 'Confirm PIN'),
            ),
            const SizedBox(height: 16),
            _saving
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _savePin,
                    child: const Text('Save PIN'),
                  ),
            const SizedBox(height: 12),
            Text(_message, style: const TextStyle(color: Colors.green)),
          ],
        ),
      ),
    );
  }
}
