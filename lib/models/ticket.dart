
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
  });
}
