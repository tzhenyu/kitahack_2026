import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/settings_view_model.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final _controller = TextEditingController();

  Future<void> _validate() async {
    final viewModel = context.read<SettingsViewModel>();
    final has = await viewModel.hasPin();
    if (!mounted) return;
    if (!has) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No PIN set. Please set a PIN first.')),
      );
      return;
    }
    final ok = await viewModel.validatePin(_controller.text.trim());
    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacementNamed(context, '/parent');
    } else if (viewModel.errorMessage != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(viewModel.errorMessage!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enter PIN')),
      body: Consumer<SettingsViewModel>(
        builder: (context, viewModel, child) {
          return Padding(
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
                if (viewModel.isLoading)
                  const CircularProgressIndicator()
                else
                  ElevatedButton(
                    onPressed: _validate,
                    child: const Text('Submit'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
