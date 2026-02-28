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
import '../screens/onboarding_screen.dart';
import '../theme/app_colors.dart';

class ParentHome extends StatefulWidget {
  const ParentHome({super.key});

  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome> {
  List<ChildProfile> _children = [];
  bool _onboardingShown = false;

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
        if (_children.isEmpty && !_onboardingShown) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showOnboardingDialog();
          });
        }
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
          shouldGenerateFresh: true,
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

  Future<void> _showOnboardingDialog() async {
    _onboardingShown = true;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const OnboardingScreen(asDialog: true),
    );
    // Reload children after possible creation
    await _loadChildren();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: false, // Remove back button
        title: const Text(
          'Jambat',
          style: TextStyle(
            color: AppColors.skyNightNavy,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.skyNightNavy),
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
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.skyGradient),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header ──
                      const Text(
                        'Parent Dashboard',
                        style: TextStyle(
                          fontSize: 26.0,
                          fontWeight: FontWeight.w700,
                          color: AppColors.skyNightNavy,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      const Text(
                        'Manage your children\'s growth and activities.',
                        style: TextStyle(
                          fontSize: 14.0,
                          color: AppColors.skyTwilight,
                        ),
                      ),
                      const SizedBox(height: 20.0),

                      // ── Children Section ──
                      if (_children.isEmpty)
                        // Compact empty-state card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 28.0,
                            horizontal: 20.0,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.skyCloud,
                            borderRadius: BorderRadius.circular(20.0),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.skyNightNavy.withValues(
                                  alpha: 0.06,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.child_friendly_rounded,
                                size: 48,
                                color: AppColors.skyDayBlue.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No children profiles yet',
                                style: TextStyle(
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.skyNightNavy,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: () => _showOnboardingDialog(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.skyNightNavy,
                                  side: const BorderSide(
                                    color: AppColors.skyDayBlue,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 10,
                                  ),
                                ),
                                child: const Text('Add Your First Child'),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Your Children',
                              style: TextStyle(
                                fontSize: 18.0,
                                fontWeight: FontWeight.w600,
                                color: AppColors.skyNightNavy,
                              ),
                            ),
                            const SizedBox(height: 12.0),
                            ..._children.map((child) => _buildChildCard(child)),
                          ],
                        ),

                      const SizedBox(height: 24.0),

                      // ── Quick Actions ──
                      const Text(
                        'Quick Actions',
                        style: TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.w600,
                          color: AppColors.skyNightNavy,
                        ),
                      ),
                      const SizedBox(height: 12.0),
                      _buildActionTile(
                        icon: Icons.lock_outline,
                        iconColor: AppColors.skyDayBlue,
                        title: 'Set Parent PIN',
                        subtitle: 'Secure your switch to parent mode',
                        onPressed: () =>
                            Navigator.pushNamed(context, '/pin_setup'),
                      ),
                      const SizedBox(height: 10.0),
                      _buildActionTile(
                        icon: Icons.person_add_alt,
                        iconColor: AppColors.skySuccess,
                        title: 'Add Child Profile',
                        subtitle: 'Register a new child to track',
                        onPressed: () => _showOnboardingDialog(),
                      ),
                      const SizedBox(height: 10.0),
                      _buildActionTile(
                        icon: Icons.child_care,
                        iconColor: AppColors.skyLavender,
                        title: 'Switch to Child Mode',
                        subtitle: 'Start activities for your children',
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
                      ),
                      const SizedBox(height: 24.0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(16.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: AppColors.skyCloud,
          borderRadius: BorderRadius.circular(16.0),
          boxShadow: [
            BoxShadow(
              color: AppColors.skyNightNavy.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: Icon(icon, color: iconColor, size: 22)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.skyNightNavy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.skyTwilight,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.skyTwilight,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  /// Build a card for each child with summary button.
  Widget _buildChildCard(ChildProfile child) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 16.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      color: AppColors.skyCloud,
      child: Semantics(
        button: true,
        label: 'Open summary for ${child.name}',
        child: InkWell(
          onTap: () => _openSummaryScreen(child.id ?? '', child.name),
          borderRadius: BorderRadius.circular(16.0),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.name,
                  style: const TextStyle(
                    fontSize: 18.0,
                    fontWeight: FontWeight.w600,
                    color: AppColors.skyNightNavy,
                  ),
                ),
                const SizedBox(height: 4.0),
                const Text(
                  'View progress and insights',
                  style: TextStyle(
                    fontSize: 14.0,
                    color: AppColors.skyTwilight,
                  ),
                ),
                const SizedBox(height: 16.0),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _openSummaryScreen(child.id ?? '', child.name),
                        icon: const Icon(
                          Icons.assessment,
                          size: 18.0,
                          color: AppColors.skyCloud,
                        ),
                        label: const Text(
                          'Summary',
                          style: TextStyle(color: AppColors.skyCloud),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.skyDayBlue,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24.0),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Tooltip(
                        message: 'Preferences',
                        child: ElevatedButton(
                          onPressed: () => _openChatScreen(child.id ?? ''),
                          child: const Icon(
                            Icons.tune,
                            size: 18.0,
                            color: AppColors.skyNightNavy,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.skyMorning,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24.0),
                            ),
                            minimumSize: const Size.fromHeight(48),
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
