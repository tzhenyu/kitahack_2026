import 'package:flutter/material.dart';
import 'dart:ui';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/child_profile.dart';
import '../theme/app_colors.dart';

class ChildSelect extends StatefulWidget {
  const ChildSelect({super.key});

  @override
  State<ChildSelect> createState() => _ChildSelectState();
}

class _ChildSelectState extends State<ChildSelect> {
  final FirestoreService _fs = FirestoreService();
  final AuthService _auth = AuthService();
  bool _loading = true;
  List<ChildProfile> _children = [];

  @override
  void initState() {
    super.initState();
    _loadChildren();
  }

  Future<void> _loadChildren() async {
    final user = _auth.currentUser;
    if (user == null) return;
    setState(() => _loading = true);
    try {
      final list = await _fs.listChildren(user.uid);
      if (!mounted) return;
      setState(() => _children = list);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load children: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          'Who is playing?',
          style: TextStyle(
            color: AppColors.skyNightNavy,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.skyNightNavy),
      ),
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color(0xFFE8F0FE), // Light sky
                  Color(0xFFD4C5E2), // Soft lavender
                  Color(0xFFA8C8E8), // Soft blue
                ],
              ),
            ),
          ),
          // Blur Effect
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.white.withValues(alpha: 0.1)),
          ),

          SafeArea(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.skyNightNavy,
                    ),
                  )
                : _children.isEmpty
                ? const Center(
                    child: Text(
                      'No children found. Add one from Parent Home',
                      style: TextStyle(color: AppColors.skyNightNavy),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 16.0,
                    ),
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16.0,
                            mainAxisSpacing: 16.0,
                            childAspectRatio: 0.85,
                          ),
                      itemCount: _children.length,
                      itemBuilder: (context, i) {
                        final c = _children[i];
                        return GestureDetector(
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/child',
                            arguments: {'childId': c.id},
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.skyCloud,
                              borderRadius: BorderRadius.circular(24.0),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.skyNightNavy.withValues(
                                    alpha: 0.1,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: AppColors.skyMorning,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.skyDayBlue,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.face,
                                      size: 48,
                                      color: AppColors.skyNightNavy,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.skyNightNavy,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
