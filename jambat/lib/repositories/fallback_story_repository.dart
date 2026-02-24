import '../services/logger_service.dart';

/// Error handling utilities for story generation failures.
///
/// When story generation fails (AI unavailable, network errors, etc.),
/// the ViewModel should catch the error and trigger error UI feedback:
/// - Display error snackbar at bottom of screen
/// - Navigate back to previous page
/// - Allow user to retry or cancel
///
/// This approach ensures graceful degradation without creating poor-quality
/// fallback content that diminishes the user experience.
class FallbackStoryRepository {
  /// Log story generation failure for debugging and analytics.
  ///
  /// This method can be called when AI generation fails to provide
  /// error context without creating fallback stories.
  static void logGenerationFailure(
    String errorMessage,
    StackTrace? stackTrace,
  ) {
    Logger.error('Story generation failed: $errorMessage', null, stackTrace);
  }

  /// Error messages for different failure scenarios.
  static const String networkErrorMessage =
      'Network error. Please check your connection and try again.';
  static const String aiServiceErrorMessage =
      'Unable to generate story. Please try again later.';
  static const String timeoutErrorMessage =
      'Story generation timed out. Please try again.';
  static const String genericErrorMessage =
      'Something went wrong. Please try again.';
}
