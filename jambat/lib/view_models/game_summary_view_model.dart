import 'package:flutter/material.dart';
import '../models/game_summary.dart';
import '../repositories/game_summary_repository.dart';
import '../services/logger_service.dart';

/// ViewModel for managing game summaries display and generation.
///
/// Handles state management for:
/// - Loading summaries from Firestore
/// - Triggering AI summary generation via repository
/// - Error handling and user feedback
class GameSummaryViewModel extends ChangeNotifier {
  final GameSummaryRepository _repository;

  GameSummary? _summary;
  List<GameSummary> _recentSummaries = [];
  bool _isLoading = false;
  String? _errorMessage;

  GameSummaryViewModel({required GameSummaryRepository repository})
    : _repository = repository;

  // Getters
  GameSummary? get summary => _summary;
  List<GameSummary> get recentSummaries => _recentSummaries;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Generate a new summary or fetch the latest one.
  ///
  /// On-demand summary generation: queries recent game logs,
  /// calls Gemini AI to analyze performance, stores result in Firestore.
  Future<bool> generateSummary({
    required String parentUid,
    required String childId,
    required String childName,
    int gameLimit = 10,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      Logger.info('Generating summary for $childName');

      final result = await _repository.generateAndSaveSummary(
        parentUid: parentUid,
        childId: childId,
        childName: childName,
        gameLimit: gameLimit,
      );

      if (result == null) {
        _setError('Failed to generate summary. Please try again.');
        return false;
      }

      _summary = result;
      notifyListeners();
      Logger.info('Summary generated successfully');
      return true;
    } catch (e) {
      Logger.error('Error generating summary: $e');
      _setError('An error occurred: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Load the most recent summary for a child.
  ///
  /// Does not regenerate; simply fetches from Firestore cache.
  Future<bool> loadLatestSummary({
    required String parentUid,
    required String childId,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      Logger.info('Loading latest summary for child $childId');

      final result = await _repository.getLatestSummary(
        parentUid: parentUid,
        childId: childId,
      );

      if (result == null) {
        _setError('No summary found. Generate one first.');
        return false;
      }

      _summary = result;
      notifyListeners();
      Logger.info('Latest summary loaded');
      return true;
    } catch (e) {
      Logger.error('Error loading summary: $e');
      _setError('Failed to load summary');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Load multiple recent summaries for history viewing.
  Future<bool> loadRecentSummaries({
    required String parentUid,
    required String childId,
    int limit = 5,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      Logger.info('Loading recent summaries for child $childId');

      final results = await _repository.getSummariesByChild(
        parentUid: parentUid,
        childId: childId,
        limit: limit,
      );

      _recentSummaries = results;
      notifyListeners();
      Logger.info('Loaded ${results.length} recent summaries');
      return true;
    } catch (e) {
      Logger.error('Error loading recent summaries: $e');
      _setError('Failed to load summaries');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Clear current summary and reset state.
  void clearSummary() {
    _summary = null;
    _clearError();
    notifyListeners();
  }

  /// Private state management helpers
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }
}
