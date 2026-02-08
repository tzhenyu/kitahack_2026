import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/settings_view_model.dart';

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  String _message = '';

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

    final viewModel = context.read<SettingsViewModel>();
    await viewModel.setupPin(pin);

    if (mounted) {
      setState(() => _message = 'PIN saved');
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set Parent PIN')),
      body: Consumer<SettingsViewModel>(
        builder: (context, viewModel, child) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _pinController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    labelText: 'Enter 4-digit PIN',
                  ),
                ),
                TextField(
                  controller: _confirmController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 4,
                  decoration: const InputDecoration(labelText: 'Confirm PIN'),
                ),
                const SizedBox(height: 16),
                if (viewModel.isLoading)
                  const CircularProgressIndicator()
                else
                  ElevatedButton(
                    onPressed: _savePin,
                    child: const Text('Save PIN'),
                  ),
                const SizedBox(height: 12),
                Text(_message, style: const TextStyle(color: Colors.green)),
              ],
            ),
          );
        },
      ),
    );
  }
}
