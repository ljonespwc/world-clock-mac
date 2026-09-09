import SwiftUI

/// Accepted visual decisions that are intended to remain consistent across Mondo surfaces.
/// Screen-specific composition and geometry belong to each surface's focused style owner.
enum MeridianVisualStyle {
  static let clockFontName = "Rajdhani-Light"
  static let clockPeriodSpacing: CGFloat = 2

  // Shared explicitly so SwiftUI, AppKit window chrome, and Metal clear to the
  // same blue-charcoal rather than maintaining visually drifting copies.
  static let surfaceRed = 0.018
  static let surfaceGreen = 0.026
  static let surfaceBlue = 0.034
  static let surfaceLinearRed = surfaceRed / 12.92
  static let surfaceLinearGreen = surfaceGreen / 12.92
  static let surfaceLinearBlue = surfaceBlue / 12.92
  static let surface = Color(
    red: surfaceRed,
    green: surfaceGreen,
    blue: surfaceBlue
  )
  static let primary = Color.white.opacity(0.94)
  static let secondary = Color.white.opacity(0.64)
  static let tertiary = Color.white.opacity(0.42)
  static let separator = Color.white.opacity(0.11)

  static let accentRed = 0.48
  static let accentGreen = 0.84
  static let accentBlue = 0.86
  static let accent = Color(red: accentRed, green: accentGreen, blue: accentBlue)
  static let livingClockSelection = Color(red: 0.59, green: 0.65, blue: 1.0)
  static let live = Color(red: 0.58, green: 0.80, blue: 0.38)
  static let forecast = Color(red: 0.69, green: 0.74, blue: 0.95)

  // Accent identifies interaction and selection. Solar and lunar identify
  // actual time/daylight data. Weather symbols retain their native semantic
  // multicolour rendering; decorative phase glyphs use their surface palette's
  // neutral supporting colour rather than borrowing any of these roles.
  static let solar = Color(red: 1.0, green: 0.72, blue: 0.22)
  static let lunar = Color(red: 0.63, green: 0.77, blue: 0.91)
  static let daylight = Color(red: 0.82, green: 0.78, blue: 0.64)
  static let night = Color(red: 0.20, green: 0.29, blue: 0.38)
  static let selection = accent.opacity(0.10)
}
