import 'dart:async';
import 'dart:collection';

/// Simple token bucket rate limiter for controlling API request concurrency.
///
/// Limits the number of concurrent requests to prevent quota exceeded errors.
class RateLimiter {
  final int _maxConcurrent;
  int _activeRequests = 0;
  final Queue<Completer<void>> _waitingQueue = Queue();

  RateLimiter(this._maxConcurrent);

  /// Acquires a token from the rate limiter.
  /// Waits if maximum concurrent requests are reached.
  ///
  /// Must be followed by [release] when the request completes.
  Future<void> acquire() async {
    if (_activeRequests < _maxConcurrent) {
      _activeRequests++;
      return;
    }

    // Wait for a slot to become available
    final completer = Completer<void>();
    _waitingQueue.add(completer);
    await completer.future;
  }

  /// Releases a token back to the rate limiter.
  /// Allows the next waiting request to proceed.
  void release() {
    if (_waitingQueue.isNotEmpty) {
      final completer = _waitingQueue.removeFirst();
      completer.complete();
    } else {
      _activeRequests--;
    }
  }

  /// Get current number of active requests
  int get activeRequests => _activeRequests;

  /// Get number of requests waiting
  int get waitingCount => _waitingQueue.length;

  /// Simple wrapper to execute a function with rate limiting
  Future<T> execute<T>(Future<T> Function() fn) async {
    await acquire();
    try {
      return await fn();
    } finally {
      release();
    }
  }
}

/// Global rate limiter for Gemini API calls (max 2-3 concurrent)
///
/// This prevents quota exceeded errors by limiting request concurrency.
final geminiRateLimiter = RateLimiter(2);

/// Global rate limiter for image generation (max 2 concurrent)
///
/// Images are expensive API calls, so we limit concurrency.
final imageRateLimiter = RateLimiter(2);

/// Global rate limiter for audio generation (max 3 concurrent per batch)
///
/// Audio batches can have up to 3 concurrent, but subsequent batches wait.
final audioRateLimiter = RateLimiter(3);
