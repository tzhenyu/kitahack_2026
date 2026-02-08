import 'package:flutter/foundation.dart';

class Logger {
  static void info(String message) {
    if (kDebugMode) {
      print('\x1B[34m[INFO] $message\x1B[0m');
    }
  }

  static void success(String message) {
    if (kDebugMode) {
      print('\x1B[32m[SUCCESS] $message\x1B[0m');
    }
  }

  static void warning(String message) {
    if (kDebugMode) {
      print('\x1B[33m[WARNING] $message\x1B[0m');
    }
  }

  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      print('\x1B[31m[ERROR] $message\x1B[0m');
      if (error != null) print('\x1B[31m$error\x1B[0m');
      if (stackTrace != null) print('\x1B[31m$stackTrace\x1B[0m');
    }
  }
}
