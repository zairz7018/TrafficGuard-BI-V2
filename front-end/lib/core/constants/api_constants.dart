class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'http://127.0.0.1:8000/api';
  static const int connectTimeout = 30000;
  static const int receiveTimeout = 30000;
  static const int sendTimeout = 60000;

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String refreshToken = '/auth/refresh';
  static const String me = '/auth/me';

  // ── Dashboard ─────────────────────────────────────────────────────────────
  static const String dashboardStats = '/dashboard/stats';
  static const String dashboardActivities = '/dashboard/activities';
  static const String dashboardChartData = '/dashboard/chart';

  // ── Infractions (Violations) ──────────────────────────────────────────────
  static const String infractions = '/infractions';
  static String infractionById(String id) => '/infractions/$id';
  static String updateInfractionStatus(String id) => '/infractions/$id/statut';

  // ── Vehicles ──────────────────────────────────────────────────────────────
  static const String vehicles = '/vehicules';
  static String vehicleById(String id) => '/vehicules/$id';
  static String vehicleHistory(String id) => '/vehicules/$id/historique';

  // ── Alerts ────────────────────────────────────────────────────────────────
  static const String alerts = '/alertes';
  static String alertById(String id) => '/alertes/$id';
  static String acknowledgeAlert(String id) => '/alertes/$id/marquer-lu';

  // ── Black Spots ───────────────────────────────────────────────────────────
  static const String blackSpots = '/pointsnoirs';
  static String blackSpotById(String id) => '/pointsnoirs/$id';

  // ── Video ─────────────────────────────────────────────────────────────────
  static const String videoUpload = '/upload-video';
  static const String videoUploadRedlight = '/upload-video-redlight';
  static String videoResults(String id) => '/video/$id/results';
  static const String videoList = '/video';

  // ── Profile ───────────────────────────────────────────────────────────────
  static const String profile = '/profile';
  static const String updatePassword = '/profile/password';
  static const String updateAvatar = '/profile/avatar';

  // ── Statistics ────────────────────────────────────────────────────────────
  static const String statistics = '/statistics';
  static const String statisticsByPeriod = '/statistics/period';
}
