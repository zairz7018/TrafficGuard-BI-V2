class AppConstants {
  AppConstants._();

  // ── Storage keys ──────────────────────────────────────────────────────────
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userKey = 'user_data';
  static const String themeKey = 'app_theme';
  static const String localeKey = 'app_locale';

  // ── Pagination ────────────────────────────────────────────────────────────
  static const int defaultPageSize = 20;
  static const int defaultPage = 1;

  // ── Roles ─────────────────────────────────────────────────────────────────
  static const String roleAdmin = 'admin';
  static const String roleAgent = 'agent';
  static const String roleDecisionMaker = 'decision_maker';

  // ── Locales ───────────────────────────────────────────────────────────────
  static const String localeFr = 'fr';
  static const String localeAr = 'ar';

  // ── Infraction severity ───────────────────────────────────────────────────
  static const String severityLow = 'low';
  static const String severityMedium = 'medium';
  static const String severityHigh = 'high';
  static const String severityCritical = 'critical';

  // ── Alert status ──────────────────────────────────────────────────────────
  static const String alertStatusPending = 'pending';
  static const String alertStatusAcknowledged = 'acknowledged';
  static const String alertStatusResolved = 'resolved';

  // ── Vehicle status ────────────────────────────────────────────────────────
  static const String vehicleStatusActive = 'active';
  static const String vehicleStatusSuspended = 'suspended';
  static const String vehicleStatusStolen = 'stolen';

  // ── Black spot risk ───────────────────────────────────────────────────────
  static const String riskHigh = 'high';
  static const String riskMedium = 'medium';
  static const String riskLow = 'low';

  // ── Max upload size (100 MB) ──────────────────────────────────────────────
  static const int maxVideoSizeBytes = 100 * 1024 * 1024;
}
