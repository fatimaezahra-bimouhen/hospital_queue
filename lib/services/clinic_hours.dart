// Horaires d'ouverture : l'administration n'agit que pendant ces heures.
class ClinicHours {
  // Mettre false uniquement pour tester en dehors des heures de travail.
  static const bool enforce = true;

  static const int openMinutes = 8 * 60 + 30; // 08:30
  static const int closeMinutes = 17 * 60 + 30; // 17:30

  static const String closedMessage =
      'Hors des heures de travail (08:30 - 17:30). Action impossible.';

  static bool isWithinHours(DateTime time) {
    final minutes = time.hour * 60 + time.minute;
    return minutes >= openMinutes && minutes < closeMinutes;
  }

  static bool get isOpen => !enforce || isWithinHours(DateTime.now());

  static void ensureOpen() {
    if (!isOpen) throw StateError(closedMessage);
  }
}
