import 'package:flutter/material.dart';

/// Centralized color constants for the Jambat "Calm Sky" design system.
///
/// Palette inspired by gentle day/dusk skies — low stimulation,
/// appropriate for young children and calming for parents.
class AppColors {
  AppColors._();

  // ── Core Sky Palette ──────────────────────────────────────────────

  /// Light background, surfaces — soft morning sky.
  static const Color skyMorning = Color(0xFFE8F0FE);

  /// Gradient top, primary accent — clear day blue.
  static const Color skyDayBlue = Color(0xFFA8C8E8);

  /// Gradient bottom, warm accent — sunset dusk.
  static const Color skyDusk = Color(0xFFF5D5C8);

  /// Primary text, headings, logo — deep night navy.
  static const Color skyNightNavy = Color(0xFF2C3E6B);

  /// Secondary text, hints, subtle labels — twilight grey-blue.
  static const Color skyTwilight = Color(0xFF7B8DAA);

  /// Cards, buttons, input field backgrounds — pure cloud white.
  static const Color skyCloud = Color(0xFFFFFFFF);

  /// Loading indicators, disabled states — soft lavender.
  static const Color skyLavender = Color(0xFFD4C5E2);

  /// Error text and borders — muted warm red.
  static const Color skyError = Color(0xFFC97B7B);

  /// Success messages — muted gentle green.
  static const Color skySuccess = Color(0xFF7BC97B);

  // ── Derived Values ────────────────────────────────────────────────

  /// Standard full-screen background gradient (top → bottom).
  static const LinearGradient skyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [skyDayBlue, skyMorning, skyDusk],
    stops: [0.0, 0.5, 1.0],
  );

  /// Subtle button border color.
  static const Color buttonBorder = Color(0xFFD1D5DB);
}
