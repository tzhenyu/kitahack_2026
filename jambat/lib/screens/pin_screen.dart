import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../view_models/settings_view_model.dart';

/// PIN entry screen with custom dot indicators and numeric keypad.
///
/// Used to switch from Child → Parent mode (secure exit).
class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _pin = '';
  String? _error;

  void _addDigit(String digit) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == 4) {
      _validate();
    }
  }

  void _removeDigit() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _validate() async {
    final viewModel = context.read<SettingsViewModel>();
    final has = await viewModel.hasPin();
    if (!mounted) return;
    if (!has) {
      setState(() {
        _error = 'No PIN set. Please set up a PIN first.';
        _pin = '';
      });
      return;
    }
    final ok = await viewModel.validatePin(_pin);
    if (!mounted) return;
    if (ok) {
      Navigator.pushReplacementNamed(context, '/parent');
    } else {
      setState(() {
        _error = 'Incorrect PIN. Try again.';
        _pin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.skyGradient),
        child: SafeArea(
          child: Consumer<SettingsViewModel>(
            builder: (context, viewModel, child) {
              return Column(
                children: [
                  // ── Back Button ──────────────────────────────
                  Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          size: 32,
                          color: AppColors.skyNightNavy,
                        ),
                      ),
                    ),
                  ),

                  // ── Scrollable Content ───────────────────────
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        children: [
                          const SizedBox(height: 24),

                          // ── Lock Icon ────────────────────────
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 48,
                            color: AppColors.skyTwilight.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 16),

                          // ── Title ────────────────────────────
                          Text(
                            'Enter parent PIN',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Enter your 4-digit PIN to continue',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.skyTwilight),
                          ),

                          const SizedBox(height: 32),

                          // ── PIN Dots ─────────────────────────
                          _PinDots(filledCount: _pin.length),

                          // ── Error Message ────────────────────
                          SizedBox(
                            height: 40,
                            child: _error != null
                                ? Center(
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        color: AppColors.skyError,
                                        fontSize: 13,
                                      ),
                                    ),
                                  )
                                : null,
                          ),

                          // ── Loading or Keypad ────────────────
                          if (viewModel.isLoading)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(),
                            )
                          else
                            _NumericKeypad(
                              onDigit: _addDigit,
                              onDelete: _removeDigit,
                            ),

                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Displays 4 circular dots — filled for entered digits.
class _PinDots extends StatelessWidget {
  final int filledCount;

  const _PinDots({required this.filledCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        final isFilled = index < filledCount;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: isFilled ? 18 : 16,
          height: isFilled ? 18 : 16,
          decoration: BoxDecoration(
            color: isFilled ? AppColors.skyNightNavy : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: isFilled ? AppColors.skyNightNavy : AppColors.skyLavender,
              width: 2,
            ),
          ),
        );
      }),
    );
  }
}

/// A 4×3 numeric keypad (1–9, empty, 0, backspace).
///
/// Constrained to a max width of 300px so buttons stay compact on
/// tablets and wide screens.
class _NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  const _NumericKeypad({required this.onDigit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.8,
        ),
        itemCount: keys.length,
        itemBuilder: (context, index) {
          final key = keys[index];
          if (key.isEmpty) return const SizedBox.shrink();

          if (key == '⌫') {
            return _KeypadButton(
              onTap: onDelete,
              child: const Icon(
                Icons.backspace_outlined,
                color: AppColors.skyTwilight,
                size: 22,
              ),
            );
          }

          return _KeypadButton(
            onTap: () => onDigit(key),
            child: Text(
              key,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: AppColors.skyNightNavy,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Individual keypad button with subtle tap feedback.
class _KeypadButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _KeypadButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.skyCloud.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: AppColors.skyDayBlue.withValues(alpha: 0.3),
        child: Center(child: child),
      ),
    );
  }
}
