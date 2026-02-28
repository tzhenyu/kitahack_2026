import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../view_models/login_view_model.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/logger_service.dart';

/// Login screen with calming sky-gradient background and Google sign-in.
///
/// Layout: Logo → tagline → Google button → footer.
/// All business logic is unchanged from the original implementation.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  late final AnimationController _breathingController;
  late final Animation<double> _breathingAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();

    _breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _breathingAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(
        parent: _breathingController,
        curve: Curves.easeInOutSine,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAutoLogin();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _breathingController.dispose();
    super.dispose();
  }

  void _checkAutoLogin() async {
    final viewModel = context.read<LoginViewModel>();
    if (viewModel.authRepository.currentUser != null) {
      Logger.info('Auto-login detected, identifying persona...');
      try {
        _onSignInSuccess(context);
      } catch (e) {
        viewModel.setLoading(false);
      }
    } else {
      viewModel.setLoading(false);
    }
  }

  void _onSignInSuccess(BuildContext context) async {
    final viewModel = context.read<LoginViewModel>();
    try {
      final route = await viewModel.getNextRoute();
      if (!context.mounted) return;
      // Always navigate to parent home after sign-in; ParentHome will
      // present onboarding dialog if the account needs it.
      if (route == '/onboarding') {
        Navigator.pushReplacementNamed(context, '/parent');
      } else {
        Navigator.pushReplacementNamed(context, route);
      }
    } catch (e) {
      if (context.mounted) {
        viewModel.setLoading(false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.skyError,
            content: Text('Something went wrong: $e'),
          ),
        );
      }
    }
  }

  void _signInWithGoogle() async {
    final viewModel = context.read<LoginViewModel>();
    final success = await viewModel.signInWithGoogle();
    if (success && mounted) {
      _onSignInSuccess(context);
    } else if (mounted && viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.skyError,
          content: Text('Login failed: ${viewModel.errorMessage}'),
        ),
      );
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
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Consumer<LoginViewModel>(
              builder: (context, viewModel, child) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      const Spacer(flex: 3),

                      // ── Logo ──────────────────────────────────
                      _buildLogo(),

                      const SizedBox(height: 12),

                      // ── Tagline ───────────────────────────────
                      Text(
                        'Family moments, made meaningful',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.skyTwilight,
                        ),
                      ),

                      const Spacer(flex: 2),

                      // ── Sign In Button / Loading ──────────────
                      if (viewModel.isLoading)
                        const SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      else
                        _buildGoogleButton(),

                      const Spacer(flex: 3),

                      // ── Footer ────────────────────────────────
                      Text(
                        'For families ♡',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.skyTwilight.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Cloud icon — slow, ambient breathing animation
        AnimatedBuilder(
          animation: _breathingAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _breathingAnimation.value,
              child: SvgPicture.asset(
                'assets/images/cloud.svg',
                width: 64,
                height: 64,
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          'jambat',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontSize: 40,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _signInWithGoogle,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Google "G" logo approximation using text
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.skyCloud,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Center(
                child: Text(
                  'G',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.skyNightNavy,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text('Sign in with Google'),
          ],
        ),
      ),
    );
  }
}
