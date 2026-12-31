
class Ticket {
  final String id;
  final String number;
  final String service;
  final String status;
  final DateTime createdAt;
  final String? doctorId;
  final String? doctorName;
  final String? appointmentId;
  final String? patientName;
  final String? publicPatientName;
  final bool allowNameAnnouncement;
  final String? timeSlot;
  final bool priority;

  Ticket({
    required this.id,
    required this.number,
    required this.service,
    required this.status,
    required this.createdAt,
    this.doctorId,
    this.doctorName,
    this.appointmentId,
    this.patientName,
    this.publicPatientName,
    this.allowNameAnnouncement = false,
    this.timeSlot,
    this.priority = false,
  });

  // Ordre de passage : urgences, puis heure du rendez-vous, puis arrivée.
  static int compareQueue(Ticket a, Ticket b) {
    if (a.priority != b.priority) return a.priority ? -1 : 1;

    final slot = (a.timeSlot ?? '99:99').compareTo(b.timeSlot ?? '99:99');
    if (slot != 0) return slot;

    return a.createdAt.compareTo(b.createdAt);
  }
}
