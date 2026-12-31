import 'package:flutter_test/flutter_test.dart';
import 'package:hospital_queue/models/ticket.dart';
import 'package:hospital_queue/services/clinic_hours.dart';

Ticket ticket(String id, String slot, {bool priority = false}) => Ticket(
  id: id,
  number: id,
  service: 'Test',
  status: 'En attente',
  createdAt: DateTime(2026, 1, 1),
  timeSlot: slot,
  priority: priority,
);

void main() {
  test('La file suit les urgences puis l’heure du rendez-vous', () {
    final queue = [
      ticket('b', '10:00'),
      ticket('a', '09:00'),
      ticket('u', '16:00', priority: true),
    ]..sort(Ticket.compareQueue);

    expect(queue.map((t) => t.id), ['u', 'a', 'b']);
  });

  test('Aucune activité en dehors des heures de travail', () {
    expect(ClinicHours.isWithinHours(DateTime(2026, 1, 5, 10)), true);
    expect(ClinicHours.isWithinHours(DateTime(2026, 1, 5, 20)), false);
    expect(ClinicHours.isWithinHours(DateTime(2026, 1, 5, 8)), false);
  });
}
