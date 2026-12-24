/// Règles de validation des formulaires.
class Validators {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Saisis ton email';
    if (!_emailRegex.hasMatch(value.trim())) return 'Email invalide';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Saisis ton mot de passe';
    if (value.length < 6) return '6 caractères minimum';
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().length < 2) return 'Champ obligatoire (2 lettres min.)';
    return null;
  }
}
