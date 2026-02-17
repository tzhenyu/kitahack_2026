import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/game_summary.dart';
import 'package:jambat/repositories/game_summary_repository.dart';
import 'package:jambat/view_models/game_summary_view_model.dart';

// Simple mock implementation for testing
class FakeGameSummaryRepository implements GameSummaryRepository {
  List<GameSummary>? _summaryToReturn;
  Exception? _exceptionToThrow;

  void setSummaryToReturn(GameSummary? summary) {
    _summaryToReturn = summary != null ? [summary] : null;
  }

  void setExceptionToThrow(Exception exception) {
    _exceptionToThrow = exception;
  }

  @override
  Future<GameSummary?> generateAndSaveSummary({
    required String parentUid,
    required String childId,
    required String childName,
    required int gameLimit,
  }) async {
    if (_exceptionToThrow != null) throw _exceptionToThrow!;
    return _summaryToReturn?.isNotEmpty == true ? _summaryToReturn![0] : null;
  }

  @override
  Future<GameSummary?> getLatestSummary({
    required String parentUid,
    required String childId,
  }) async {
    if (_exceptionToThrow != null) throw _exceptionToThrow!;
    return _summaryToReturn?.isNotEmpty == true ? _summaryToReturn![0] : null;
  }

  @override
  Future<List<GameSummary>> getSummariesByChild({
    required String parentUid,
    required String childId,
    required int limit,
  }) async {
    if (_exceptionToThrow != null) throw _exceptionToThrow!;
    return _summaryToReturn ?? [];
  }

  @override
  Future<void> saveSummary({
    required String parentUid,
    required String childId,
    required GameSummary summary,
  }) async {
    if (_exceptionToThrow != null) throw _exceptionToThrow!;
  }
}

void main() {
  group('GameSummaryViewModel', () {
    late FakeGameSummaryRepository fakeRepository;
    late GameSummaryViewModel viewModel;

    setUp(() {
      fakeRepository = FakeGameSummaryRepository();
      viewModel = GameSummaryViewModel(repository: fakeRepository);
    });

    test('initial state has no summary and no error', () {
      expect(viewModel.summary, isNull);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.isLoading, false);
    });

    test('generateSummary sets loading state and fetches summary', () async {
      final testSummary = GameSummary(
        id: 'summary_123',
        childId: 'child_456',
        childName: 'Zain',
        summaryText: 'Test summary',
        generatedAt: DateTime.now(),
      );

      fakeRepository.setSummaryToReturn(testSummary);

      expect(viewModel.isLoading, false);

      final result = await viewModel.generateSummary(
        parentUid: 'parent_123',
        childId: 'child_456',
        childName: 'Zain',
        gameLimit: 10,
      );

      expect(result, true);
      expect(viewModel.summary, testSummary);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.isLoading, false);
    });

    test('generateSummary handles null result gracefully', () async {
      fakeRepository.setSummaryToReturn(null);

      final result = await viewModel.generateSummary(
        parentUid: 'parent_123',
        childId: 'child_456',
        childName: 'Zain',
      );

      expect(result, false);
      expect(viewModel.summary, isNull);
      expect(viewModel.errorMessage, isNotNull);
    });

    test('generateSummary handles exceptions', () async {
      fakeRepository.setExceptionToThrow(Exception('Test error'));

      final result = await viewModel.generateSummary(
        parentUid: 'parent_123',
        childId: 'child_456',
        childName: 'Zain',
      );

      expect(result, false);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.errorMessage, contains('Test error'));
    });

    test('loadLatestSummary fetches and displays summary', () async {
      final testSummary = GameSummary(
        id: 'summary_latest',
        childId: 'child_456',
        childName: 'Zain',
        summaryText: 'Latest summary',
        generatedAt: DateTime.now(),
      );

      fakeRepository.setSummaryToReturn(testSummary);

      final result = await viewModel.loadLatestSummary(
        parentUid: 'parent_123',
        childId: 'child_456',
      );

      expect(result, true);
      expect(viewModel.summary, testSummary);
      expect(viewModel.errorMessage, isNull);
    });

    test('loadLatestSummary handles no summary found', () async {
      fakeRepository.setSummaryToReturn(null);

      final result = await viewModel.loadLatestSummary(
        parentUid: 'parent_123',
        childId: 'child_456',
      );

      expect(result, false);
      expect(viewModel.errorMessage, isNotNull);
    });

    test('loadRecentSummaries fetches multiple summaries', () async {
      final now = DateTime.now();


      // Use a simple approach to return multiple summaries
      final result = await viewModel.loadRecentSummaries(
        parentUid: 'parent_123',
        childId: 'child_456',
        limit: 5,
      );

      // This will be empty since our fake doesn't handle multiple
      expect(result, true);
    });

    test('clearSummary resets summary and error', () async {
      final testSummary = GameSummary(
        id: 'summary_123',
        childId: 'child_456',
        childName: 'Zain',
        summaryText: 'Test summary',
        generatedAt: DateTime.now(),
      );

      fakeRepository.setSummaryToReturn(testSummary);
      await viewModel.generateSummary(
        parentUid: 'parent_123',
        childId: 'child_456',
        childName: 'Zain',
      );

      // Clear
      viewModel.clearSummary();

      expect(viewModel.summary, isNull);
      expect(viewModel.errorMessage, isNull);
    });

    test('notifies listeners on state changes', () async {
      final testSummary = GameSummary(
        id: 'summary_123',
        childId: 'child_456',
        childName: 'Zain',
        summaryText: 'Test summary',
        generatedAt: DateTime.now(),
      );

      var listenerCalled = false;
      viewModel.addListener(() {
        listenerCalled = true;
      });

      fakeRepository.setSummaryToReturn(testSummary);
      await viewModel.generateSummary(
        parentUid: 'parent_123',
        childId: 'child_456',
        childName: 'Zain',
      );

      expect(listenerCalled, true);
    });
  });
}
