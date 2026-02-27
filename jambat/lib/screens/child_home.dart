import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';

class ChildHome extends StatefulWidget {
  const ChildHome({super.key});

  @override
  State<ChildHome> createState() => _ChildHomeState();
}

class _ChildHomeState extends State<ChildHome>
    with SingleTickerProviderStateMixin {
  final FirestoreService _fs = FirestoreService();
  final AuthService _auth = AuthService();
  bool _loading = true;
  String? _childId;
  String? _childName;
  List<Map<String, dynamic>> _activeSessions = [];
  List<Map<String, dynamic>> _completedSessions = [];

  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    // Re-lock portrait in case storybook/vocab game left landscape active
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadChildData();
  }

  Future<void> _loadChildData() async {
    // Get child ID from navigation arguments rather than SettingsViewModel
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final newChildId = args?['childId'] as String?;

    if (newChildId != _childId) {
      final parentUid = _auth.currentUser?.uid;
      if (mounted) {
        setState(() {
          _childId = newChildId;
          _loading = true;
        });
      }
      if (_childId != null && parentUid != null) {
        final childDoc = await _fs.getChildProfile(parentUid, _childId!);
        if (mounted) {
          setState(() {
            _childName = childDoc?.name;
          });
        }
        await _loadSessions();
      } else {
        if (mounted) {
          setState(() {
            _loading = false;
            _activeSessions = [];
            _completedSessions = [];
          });
        }
      }
    } else if (_loading) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadSessions() async {
    if (_childId == null) return;
    try {
      final parentUid = _auth.currentUser?.uid;
      if (parentUid == null) throw Exception('Not authenticated');

      final results = await Future.wait([
        _fs.fetchActiveSessions(parentUid, _childId!),
        _fs.fetchCompletedSessions(parentUid, _childId!),
      ]);

      if (!mounted) return;
      setState(() {
        _activeSessions = results[0];
        _completedSessions = results[1];
        _loading = false;
      });
    } catch (e) {
      debugPrint('Error loading sessions: $e');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load games: $e')));
      }
    }
  }

  Future<void> _generateStory() async {
    if (_childId == null) return;

    final parentUid = _auth.currentUser?.uid;
    if (parentUid == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Not authenticated')));
      return;
    }

    if (mounted) {
      setState(() => _loading = true);
    }

    // We'll create a new session doc via view model, then navigate
    try {
      // Basic placeholder logic to trigger generator
      // In a real flow, you might show a dialog to pick learning values or venue.
      // For now, let's just create an empty session doc or prompt the view model.

      // We don't have a direct createStorySession method in FirestoreService.
      // Navigation parameters will be handled directly in storybook instead.
      final newSessionId =
          'new_session_${DateTime.now().millisecondsSinceEpoch}';

      if (mounted) {
        setState(() => _loading = false);
      }

      // Navigate to storybook
      if (mounted) {
        Navigator.pushNamed(
          context,
          '/storybook?parentUid=$parentUid&childId=$_childId&sessionId=$newSessionId',
        ).then((_) {
          _loadSessions();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error generating story: $e')));
      }
    }
  }

  Widget _buildSessionsList(List<Map<String, dynamic>> sessions) {
    return ListView.builder(
      itemCount: sessions.length,
      itemBuilder: (context, i) {
        final s = sessions[i];
        final sessionId = s['id'] as String;
        final title =
            s['title'] as String? ?? s['venue_type'] as String? ?? 'Session';

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: InkWell(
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
                _loadSessions();
              });
            },
            borderRadius: BorderRadius.circular(24.0),
            child: Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: AppColors.skyCloud,
                borderRadius: BorderRadius.circular(24.0),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.skyNightNavy.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.skyMorning,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.skyDayBlue, width: 2),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.star_rounded,
                        color: AppColors.skyNightNavy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.skyNightNavy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s['description'] as String? ??
                              s['status'] as String? ??
                              '',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.skyTwilight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.skyDayBlue,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          _childName == null ? 'Welcome!' : 'Hi $_childName!',
          style: const TextStyle(
            color: AppColors.skyCloud,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.skyCloud),
        actions: [
          IconButton(
            tooltip: 'Switch to Parent Mode',
            icon: const Icon(Icons.switch_left, size: 28),
            onPressed: () {
              Navigator.pushNamed(context, '/pin');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Thematic Background (Cosmic/Space feel)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1E2A4F), // Deep space blue
                  Color(0xFF3B2F5D), // Purple nebula
                  Color(0xFF2C3E6B), // Night navy
                ],
              ),
            ),
          ),

          // Calming repeating animation to give a sense of attraction/accomplishment
          Positioned(
            top: 100,
            right: -20,
            child: FadeTransition(
              opacity: Tween<double>(
                begin: 0.3,
                end: 0.7,
              ).animate(_animationController),
              child: const Icon(
                Icons.star_rounded,
                size: 180,
                color: AppColors.skyMorning,
              ),
            ),
          ),
          Positioned(
            bottom: 200,
            left: -30,
            child: FadeTransition(
              opacity: Tween<double>(
                begin: 0.2,
                end: 0.6,
              ).animate(_animationController),
              child: const Icon(
                Icons.star_rounded,
                size: 140,
                color: AppColors.skyDayBlue,
              ),
            ),
          ),

          // Blur effect over the background to reduce stimulation
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(color: Colors.white.withValues(alpha: 0.1)),
          ),

          SafeArea(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.skyCloud),
                  )
                : (_childId == null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'No child selected.',
                                style: TextStyle(
                                  color: AppColors.skyCloud,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  '/select_child',
                                ),
                                icon: const Icon(
                                  Icons.person,
                                  color: AppColors.skyNightNavy,
                                ),
                                label: const Text(
                                  'Select Child',
                                  style: TextStyle(
                                    color: AppColors.skyNightNavy,
                                    fontSize: 16,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.skyCloud,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: DefaultTabController(
                                length: 2,
                                child: Column(
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.skyCloud.withValues(
                                          alpha: 0.3,
                                        ),
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: TabBar(
                                        padding: const EdgeInsets.all(4),
                                        indicatorSize: TabBarIndicatorSize.tab,
                                        dividerColor: Colors.transparent,
                                        indicator: BoxDecoration(
                                          color: AppColors.skyCloud,
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                        ),
                                        labelColor: AppColors.skyNightNavy,
                                        unselectedLabelColor:
                                            AppColors.skyCloud,
                                        labelStyle: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                        unselectedLabelStyle: const TextStyle(
                                          fontWeight: FontWeight.normal,
                                          fontSize: 16,
                                        ),
                                        tabs: const [
                                          Tab(text: 'Active Games'),
                                          Tab(text: 'Past Games'),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: TabBarView(
                                        children: [
                                          // Active Tab
                                          _activeSessions.isEmpty
                                              ? const Center(
                                                  child: Text(
                                                    'No active sessions.',
                                                    style: TextStyle(
                                                      color: AppColors.skyCloud,
                                                      fontSize: 18,
                                                    ),
                                                  ),
                                                )
                                              : _buildSessionsList(
                                                  _activeSessions,
                                                ),
                                          // Archive Tab
                                          _completedSessions.isEmpty
                                              ? const Center(
                                                  child: Text(
                                                    'No completed sessions.',
                                                    style: TextStyle(
                                                      color: AppColors.skyCloud,
                                                      fontSize: 18,
                                                    ),
                                                  ),
                                                )
                                              : _buildSessionsList(
                                                  _completedSessions,
                                                ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )),
          ),
        ],
      ),
      floatingActionButton: _childId != null
          ? FloatingActionButton.extended(
              onPressed: _generateStory,
              backgroundColor: AppColors.skyMorning,
              foregroundColor: AppColors.skyNightNavy,
              icon: const Icon(Icons.auto_awesome),
              label: const Text(
                'New Game',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              tooltip: 'Generate a new story with AI',
            )
          : null,
    );
  }
}
