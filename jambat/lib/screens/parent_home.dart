import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/app_config.dart';
import '../models/child_profile.dart';
import '../view_models/login_view_model.dart';
import '../theme/app_colors.dart';
import '../screens/game_summary_screen.dart';
import '../screens/chat_screen.dart';

class ParentHome extends StatefulWidget {
  const ParentHome({super.key});

  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  List<ChildProfile> _children = [];

  @override
  void initState() {
    super.initState();
    // Re-lock portrait in case storybook/vocab game left landscape active
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _loadChildren();
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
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
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.skyGradient),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Children Summary Cards Section
                      if (_children.isNotEmpty) ...[
                        Text(
                          'Your Children',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: AppColors.skyNightNavy,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 12),
                        ..._children.map((child) => _buildChildCard(child)),
                        const SizedBox(height: 16),
                      ],
                      _buildInsightsCard(context),
                      const SizedBox(height: 16),
                      _buildProgressiveMetricsCard(context),
                      const SizedBox(height: 16),
                      _buildArtworkGallery(context),
                    ],
                  ),
                ),
              ),
              _buildFooterActions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          RotationTransition(
            turns: _spinController,
            child: SvgPicture.asset(
              'assets/images/sun.svg',
              width: 48,
              height: 48,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Parent Dashboard',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.skyNightNavy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.skyNightNavy),
            onPressed: _onLogout,
            tooltip: 'Logout',
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsCard(BuildContext context) {
    return Card(
      color: AppColors.skyCloud,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: AppColors.skyTwilight),
                const SizedBox(width: 12),
                Text(
                  'Today\'s Insight',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.skyNightNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Ali is highly engaged during puzzles. Try reading a short story next time to balance the activity.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.skyNightNavy),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressiveMetricsCard(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Card(
            color: AppColors.skyCloud,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Focus Time',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.skyTwilight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '24m',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.skyNightNavy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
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
              icon: const Icon(Icons.child_care),
              label: const Text('Switch to Child Mode'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.skyTwilight,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build a card for each child with summary button.
  Widget _buildChildCard(ChildProfile child) {
    return Card(
      color: AppColors.skyCloud,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.skyNightNavy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  'View progress and insights',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.skyTwilight),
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
