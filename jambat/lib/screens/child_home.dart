import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../view_models/settings_view_model.dart';
import '../view_models/storybook_view_model.dart';
import '../theme/app_colors.dart';

class ChildHome extends StatefulWidget {
  const ChildHome({super.key});

  @override
  State<ChildHome> createState() => _ChildHomeState();
}

class _ChildHomeState extends State<ChildHome> {
  final FirestoreService _fs = FirestoreService();
  final AuthService _auth = AuthService();
  bool _loading = true;
  String? _childId;
  String? _childName;
  List<Map<String, dynamic>> _activeSessions = [];
  List<Map<String, dynamic>> _completedSessions = [];

  @override
  void initState() {
    super.initState();
    // Re-lock portrait in case storybook/vocab game left landscape active
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    _childId = args == null ? null : args['childId'] as String?;
    _loadSessions();
    _loadChildName();
    _persistChildMode();
  }

  Future<void> _persistChildMode() async {
    final viewModel = context.read<SettingsViewModel>();
    await viewModel.switchToChildMode();
  }

  Future<void> _loadChildName() async {
    if (_childId == null) return;

    final parentUid = _auth.currentUser?.uid;
    if (parentUid == null) return;

    try {
      final profile = await _fs.getChildProfile(parentUid, _childId!);
      if (mounted && profile != null) {
        setState(() => _childName = profile.name);
      }
    } catch (e) {
      // Silently fail - will just show the child ID
    }
  }

  Future<void> _generateStory() async {
    if (_childId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a child first')),
      );
      return;
    }

    // Show loading dialog
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.skyCloud,
        title: Text(
          'Generating Story',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: AppColors.skyNightNavy),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.skyLavender),
            const SizedBox(height: 16),
            Text(
              'Creating your personalized story...',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.skyTwilight),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );

    try {
      // Load preferences from Firestore for the selected child.
      final parentUid = _auth.currentUser?.uid;
      if (parentUid == null) {
        if (mounted) Navigator.pop(context);
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Not authenticated')));
        }
        return;
      }

      final prefs = await _fs.getChildPreferences(parentUid, _childId!);
      if (prefs == null) {
        if (mounted) Navigator.pop(context);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to load child preferences')),
          );
        }
        return;
      }

      // Generate story via ViewModel
      if (mounted) {
        final viewModel = context.read<StoryViewModel>();
        await viewModel.generateNewStory(
          parentUid,
          _childId!,
          prefs,
          contextTag: 'test',
        );

        if (mounted) {
          Navigator.pop(context); // Close loading dialog

          // Check if story was generated successfully
          if (viewModel.currentStory != null) {
            final storyTitle = viewModel.currentStory!.title;
            final storyId = viewModel.currentStory!.id;

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Story "$storyTitle" generated! Loading...'),
                duration: const Duration(seconds: 2),
                backgroundColor: AppColors.skySuccess,
              ),
            );

            // Refresh sessions lists to show the new story
            await _loadSessions();

            // Navigate to storybook with generated story ID
            if (mounted) {
              Navigator.pushNamed(
                context,
                '/storybook?parentUid=$parentUid&childId=$_childId&sessionId=$storyId',
              );
            }
          } else {
            // Story generation failed - abandon and show error
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Story generation failed. The server is busy. Please try again later.',
                  ),
                  duration: const Duration(seconds: 3),
                  backgroundColor: AppColors.skyError,
                ),
              );
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        // Determine error message based on error type
        String errorMessage = 'Error generating story: $e';
        if (e.toString().contains('503') ||
            e.toString().contains('UNAVAILABLE') ||
            e.toString().contains('high demand')) {
          errorMessage =
              'The AI service is currently busy. Please try again in a few moments.';
        } else if (e.toString().contains('network') ||
            e.toString().contains('socket')) {
          errorMessage =
              'Network error. Please check your connection and try again.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            duration: const Duration(seconds: 4),
            backgroundColor: AppColors.skyError,
          ),
        );
      }
    }
  }

  Future<void> _loadSessions() async {
    final user = _auth.currentUser;
    if (user == null || _childId == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final activeSessions = await _fs.fetchActiveSessions(user.uid, _childId!);
      final completedSessions = await _fs.fetchCompletedSessions(
        user.uid,
        _childId!,
      );
      if (!mounted) return;
      setState(() {
        _activeSessions = activeSessions;
        _completedSessions = completedSessions;
      });
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed to load sessions: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildSessionsList(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) {
      return Center(
        child: Text(
          'No sessions',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.skyTwilight),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: sessions.length,
      itemBuilder: (context, i) {
        final s = sessions[i];
        final sessionId = s['id'] as String? ?? 'session_$i';
        final title =
            s['title'] as String? ?? s['venue_type'] as String? ?? 'Session';

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          color: AppColors.skyCloud,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            title: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.skyNightNavy,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              s['description'] as String? ?? s['status'] as String? ?? '',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.skyTwilight),
            ),
            trailing: Icon(Icons.arrow_forward, color: AppColors.skyTwilight),
            onTap: () {
              final parentUid = _auth.currentUser?.uid;
              if (parentUid == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Not authenticated')),
                );
                return;
              }
              Navigator.pushNamed(
                context,
                '/storybook?parentUid=$parentUid&childId=$_childId&sessionId=$sessionId',
              ).then((_) {
                // Refresh session lists when returning from storybook
                _loadSessions();
              });
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.skyDayBlue,
                AppColors.skyMorning,
                AppColors.skyDusk,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Custom header with title and mode switch button
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Child Home',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  color: AppColors.skyNightNavy,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (_childName != null)
                            Text(
                              _childName!,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.skyTwilight),
                            ),
                        ],
                      ),
                      Tooltip(
                        message: 'Switch to Parent Mode',
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.skyCloud,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.skyTwilight,
                              width: 1,
                            ),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.switch_left),
                            color: AppColors.skyNightNavy,
                            onPressed: () {
                              Navigator.pushNamed(context, '/pin');
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // TabBar
                Container(
                  color: AppColors.skyCloud.withOpacity(0.5),
                  child: TabBar(
                    labelColor: AppColors.skyNightNavy,
                    unselectedLabelColor: AppColors.skyTwilight,
                    indicatorColor: AppColors.skyDayBlue,
                    indicatorWeight: 3,
                    tabs: const [
                      Tab(text: 'Active'),
                      Tab(text: 'Archive'),
                    ],
                  ),
                ),
                // Content area
                Expanded(
                  child: _loading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: AppColors.skyLavender,
                          ),
                        )
                      : (_childId == null
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'No child selected.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            color: AppColors.skyNightNavy,
                                          ),
                                    ),
                                    const SizedBox(height: 24),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.skyCloud,
                                        foregroundColor: AppColors.skyNightNavy,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 32,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                          side: BorderSide(
                                            color: AppColors.skyTwilight,
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                      onPressed: () => Navigator.pushNamed(
                                        context,
                                        '/select_child',
                                      ),
                                      child: const Text('Select Child'),
                                    ),
                                  ],
                                ),
                              )
                            : TabBarView(
                                children: [
                                  // Active Tab
                                  _activeSessions.isEmpty
                                      ? Center(
                                          child: Text(
                                            'No active sessions.',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  color: AppColors.skyTwilight,
                                                ),
                                          ),
                                        )
                                      : _buildSessionsList(_activeSessions),
                                  // Archive Tab
                                  _completedSessions.isEmpty
                                      ? Center(
                                          child: Text(
                                            'No completed sessions.',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  color: AppColors.skyTwilight,
                                                ),
                                          ),
                                        )
                                      : _buildSessionsList(_completedSessions),
                                ],
                              )),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: _childId != null
            ? FloatingActionButton.extended(
                onPressed: _generateStory,
                backgroundColor: AppColors.skyCloud,
                foregroundColor: AppColors.skyNightNavy,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(color: AppColors.skyTwilight, width: 1),
                ),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Generate Story'),
                tooltip: 'Generate a new story with AI',
              )
            : null,
      ),
    );
  }
}
