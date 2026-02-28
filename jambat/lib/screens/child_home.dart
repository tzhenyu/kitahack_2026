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
        title: const Text('Generating Story'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 50, height: 50, child: CircularProgressIndicator()),
            SizedBox(height: 16),
            Text('Creating your personalized story...'),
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
                const SnackBar(
                  content: Text(
                    'Story generation failed. The server is busy. Please try again later.',
                  ),
                  duration: Duration(seconds: 3),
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

  /// Show exit confirmation dialog using Calm Sky design.
  Future<bool> _showExitConfirmation() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: AppColors.skyCloud,
            title: const Text(
              'Put down your phone?',
              style: TextStyle(
                color: AppColors.skyNightNavy,
                fontSize: 18.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: const Text(
              'It\'s time to spend time with your family! You can come back anytime.',
              style: TextStyle(color: AppColors.skyTwilight, fontSize: 14.0),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  'Keep Playing',
                  style: TextStyle(
                    color: AppColors.skyDayBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Exit',
                  style: TextStyle(
                    color: AppColors.skyError,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  Widget _buildSessionsList(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) {
      return const Center(child: Text('No sessions'));
    }

    return ListView.builder(
      itemCount: sessions.length,
      itemBuilder: (context, i) {
        final s = sessions[i];
        final sessionId = s['id'] as String? ?? 'session_$i';
        final title =
            s['title'] as String? ?? s['venue_type'] as String? ?? 'Session';

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: ListTile(
            title: Text(title),
            subtitle: Text(
              s['description'] as String? ?? s['status'] as String? ?? '',
            ),
            trailing: const Icon(Icons.arrow_forward),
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
    return WillPopScope(
      onWillPop: _showExitConfirmation,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              _childName == null ? 'Child Home' : 'Child: $_childName',
            ),
            actions: [
              IconButton(
                tooltip: 'Switch to Parent Mode',
                icon: const Icon(Icons.switch_left),
                onPressed: () async {
                  final shouldExit = await _showExitConfirmation();
                  if (shouldExit && mounted) {
                    Navigator.pushNamed(context, '/pin');
                  }
                },
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Active'),
                Tab(text: 'Archive'),
              ],
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : (_childId == null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('No child selected.'),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/select_child'),
                              child: const Text('Select Child'),
                            ),
                          ],
                        ),
                      )
                    : TabBarView(
                        children: [
                          // Active Tab
                          _activeSessions.isEmpty
                              ? const Center(child: Text('No active sessions.'))
                              : _buildSessionsList(_activeSessions),
                          // Archive Tab
                          _completedSessions.isEmpty
                              ? const Center(
                                  child: Text('No completed sessions.'),
                                )
                              : _buildSessionsList(_completedSessions),
                        ],
                      )),
          floatingActionButton: _childId != null
              ? FloatingActionButton.extended(
                  onPressed: _generateStory,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Generate Story'),
                  tooltip: 'Generate a new story with AI',
                )
              : null,
        ),
      ),
    );
  }
}
