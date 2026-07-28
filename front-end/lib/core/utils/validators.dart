class Validators {
  Validators._();

  static String? required(String? value, [String? label]) {
    if (value == null || value.trim().isEmpty) {
      return '${label ?? 'Ce champ'} est requis.';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'L\'email est requis.';
    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (!regex.hasMatch(value.trim())) return 'Email invalide.';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Le mot de passe est requis.';
    if (value.length < 6) return 'Minimum 6 caractères.';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Le téléphone est requis.';
    final regex = RegExp(r'^\+?[0-9]{8,15}$');
    if (!regex.hasMatch(value.trim())) return 'Numéro invalide.';
    return null;
  }

  static String? plate(String? value) {
    if (value == null || value.trim().isEmpty) return 'La plaque est requise.';
    return null;
  }

  static String? latitude(String? value) {
    if (value == null || value.trim().isEmpty) return 'La latitude est requise.';
    final v = double.tryParse(value);
    if (v == null || v < -90 || v > 90) return 'Latitude invalide (-90 à 90).';
    return null;
  }

  static String? longitude(String? value) {
    if (value == null || value.trim().isEmpty) return 'La longitude est requise.';
    final v = double.tryParse(value);
    if (v == null || v < -180 || v > 180) return 'Longitude invalide (-180 à 180).';
    return null;
  }
}
