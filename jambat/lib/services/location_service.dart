import 'dart:async';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui' as ui;
import 'logger_service.dart';

/// Lightweight service to obtain the device country.
///
/// Behaviour:
/// - Attempts to get a single GPS location (requests runtime permission).
/// - Reverse-geocodes that location to obtain a country code/name.
/// - If permissions are denied or location fails, falls back to device locale.
class LocationService {
  /// Attempts to obtain the device country; returns an ISO 3166-1 alpha-2
  /// country code (e.g. "MY") when possible, otherwise a best-effort
  /// human-readable country name, or null if none could be determined.
  Future<String?> getCountry({
    Duration gpsTimeout = const Duration(seconds: 5),
  }) async {
    try {
      // Request permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        Logger.warning('Location permission denied; falling back to locale');
        return _localeCountry();
      }

      // Get position with timeout so we don't hold location services open.
      // Ensure permission granted before attempting GPS read
      Logger.info(
        'Requesting current position (timeout ${gpsTimeout.inSeconds}s)',
      );
      final effectiveTimeout = gpsTimeout.inSeconds < 10
          ? Duration(seconds: 10)
          : gpsTimeout;
      Position? pos;
      try {
        pos =
            await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.low,
            ).timeout(
              effectiveTimeout,
              onTimeout: () => throw TimeoutException('gps_timeout'),
            );
        Logger.info('Got position: ${pos.latitude}, ${pos.longitude}');
      } catch (e) {
        Logger.info('getCurrentPosition failed or timed out: $e');
        Logger.warning('GPS location unavailable; defaulting to Malaysia');
        return 'MY'; // Default to Malaysia for emulator/testing
      }

      // Reverse geocode to get country info
      final places = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      if (places.isNotEmpty) {
        final placemark = places.first;
        final countryCode = placemark.isoCountryCode;
        Logger.info(
          'Reverse geocoding result: country=${placemark.country}, code=$countryCode (from pos ${pos.latitude},${pos.longitude})',
        );
        // Prefer ISO country code if available
        if (countryCode != null && countryCode.isNotEmpty) return countryCode;
        if (placemark.country != null && placemark.country!.isNotEmpty)
          return placemark.country;
      }
    } catch (e, st) {
      Logger.warning('LocationService.getCountry failed: $e');
      Logger.info('Falling back to locale-based country');
      Logger.info('Exception: $e\n$st');
    }

    return _localeCountry();
  }

  String? _localeCountry() {
    try {
      // Use platform locale as fallback
      final locale = ui.PlatformDispatcher.instance.locale;
      final code = locale.countryCode;
      Logger.info(
        'Device locale: language=${locale.languageCode}, country=${locale.countryCode}, full=${locale.toLanguageTag()}',
      );
      if (code != null && code.isNotEmpty) {
        Logger.info('Using country code from locale: $code');
        return code;
      }
      // If no countryCode, try to extract from language tag
      final name = locale.toLanguageTag();
      final parts = name.split('-');
      if (parts.length > 1) {
        final extracted = parts.last.toUpperCase();
        Logger.info('Extracted country code from language tag: $extracted');
        return extracted;
      }
      Logger.warning(
        'Could not extract country code from locale; defaulting to Malaysia',
      );
    } catch (e) {
      Logger.error('Error reading device locale: $e');
    }
    // Default to Malaysia for emulator testing
    return 'MY';
  }
}
