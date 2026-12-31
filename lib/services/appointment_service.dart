
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';

import 'clinic_hours.dart';

class AppointmentBookingResult {
  final bool success;
  final String? bookingCode;
  final String? appointmentId;

  const AppointmentBookingResult({
    required this.success,
    this.bookingCode,
    this.appointmentId,
  });
}

class AppointmentService {
  AppointmentService._();

  static final AppointmentService instance = AppointmentService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _firestore.collection('appointments');

  CollectionReference<Map<String, dynamic>> get _tickets =>
      _firestore.collection('tickets');

  DocumentReference<Map<String, dynamic>> _counterForDoctor(
      String doctorId,
      ) {
    final safeDoctorId = Uri.encodeComponent(doctorId);

    return _firestore.collection('counters').doc('doctor_$safeDoctorId');
  }

  String _generateBookingCode() {
    const characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();

    final code = List.generate(
      10,
          (_) => characters[random.nextInt(characters.length)],
    ).join();

    return 'MT-${code.substring(0, 5)}-${code.substring(5)}';
  }

  String _hashBookingCode(String code) {
    final bytes = utf8.encode(code);
    return sha256.convert(bytes).toString();
  }

  // Identité anonyme du patient, utilisée par les règles Firestore.
  Future<void> _ensurePatientSignedIn() async {
    if (FirebaseAuth.instance.currentUser != null) return;

    try {
      await FirebaseAuth.instance.signInAnonymously();
    } catch (_) {
      // Les règles Firestore refuseront l'écriture si elle est obligatoire.
    }
  }

  // Le code reste lisible uniquement sur le téléphone du patient ;
  // Firestore n'en garde que l'empreinte.
  Future<void> _saveBookingCode(String appointmentId, String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('booking_code_$appointmentId', code);
    } catch (e) {
      debugPrint('Booking code not saved: $e');
    }
  }

  Future<String?> getSavedBookingCode(String appointmentId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('booking_code_$appointmentId');
  }

  // Vérifie le code présenté par le patient à la réception.
  Future<bool> verifyBookingCode(String appointmentId, String code) async {
    final data = await getAppointment(appointmentId);
    final hash = _hashBookingCode(code.trim().toUpperCase());

    return data?['bookingCodeHash'] == hash;
  }

  String _extractFirstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.first;
  }

  Future<bool> bookAppointment({
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String specialtyId,
    required String specialtyName,
    required DateTime date,
    required String timeSlot,
    bool allowNameAnnouncement = false,
  }) async {
    final result = await bookAppointmentWithCode(
      patientName: patientName,
      doctorId: doctorId,
      doctorName: doctorName,
      specialtyId: specialtyId,
      specialtyName: specialtyName,
      date: date,
      timeSlot: timeSlot,
      allowNameAnnouncement: allowNameAnnouncement,
    );

    return result.success;
  }

  Future<AppointmentBookingResult> bookAppointmentWithCode({
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String specialtyId,
    required String specialtyName,
    required DateTime date,
    required String timeSlot,
    bool allowNameAnnouncement = false,
  }) async {
    final dateKey =
        '${date.year.toString().padLeft(4, '0')}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';

    final timeKey = timeSlot.replaceAll(':', '');
    final appointmentId = '${doctorId}_${dateKey}_$timeKey';

    // Keep the deterministic ID to prevent duplicate bookings.
    final reference = _appointments.doc(appointmentId);

    final bookingCode = _generateBookingCode();
    final bookingCodeHash = _hashBookingCode(bookingCode);
    await _ensurePatientSignedIn();
    final patientUid = FirebaseAuth.instance.currentUser?.uid;

    final success = await _firestore.runTransaction<bool>(
          (transaction) async {
        final existingAppointment = await transaction.get(reference);

        if (existingAppointment.exists) {
          return false;
        }

        transaction.set(reference, {
          'patientName': patientName.trim(),
          'publicPatientName': allowNameAnnouncement
              ? _extractFirstName(patientName)
              : null,
          'allowNameAnnouncement': allowNameAnnouncement,
          'doctorId': doctorId,
          'doctorName': doctorName,
          'specialtyId': specialtyId,
          'specialtyName': specialtyName,
          'date': Timestamp.fromDate(
            DateTime(date.year, date.month, date.day),
          ),
          'timeSlot': timeSlot,
          'status': 'confirmed',
          'bookingCodeHash': bookingCodeHash,
          'patientUid': patientUid,
          'isGuest': patientUid == null,
          'createdAt': FieldValue.serverTimestamp(),
        });

        return true;
      },
    );

    if (success) await _saveBookingCode(appointmentId, bookingCode);

    return AppointmentBookingResult(
      success: success,
      bookingCode: success ? bookingCode : null,
      appointmentId: success ? appointmentId : null,
    );
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  getAppointmentsForDate(DateTime date) async {
    final dateOnly = DateTime(date.year, date.month, date.day);

    final snapshot = await _appointments
        .where('date', isEqualTo: Timestamp.fromDate(dateOnly))
        .get();

    final appointments = snapshot.docs.toList();

    appointments.sort((a, b) {
      final timeA = a.data()['timeSlot'] as String? ?? '';
      final timeB = b.data()['timeSlot'] as String? ?? '';
      return timeA.compareTo(timeB);
    });

    return appointments;
  }

  Future<Map<String, dynamic>?> getAppointment(String appointmentId) async {
    final snapshot = await _appointments.doc(appointmentId).get();
    return snapshot.data();
  }

  // Rendez-vous entre deux dates (la date de fin est exclue).
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  getAppointmentsBetween(DateTime start, DateTime end) async {
    final snapshot = await _appointments
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .get();

    final appointments = snapshot.docs.toList();

    appointments.sort((a, b) {
      final timeA = a.data()['timeSlot'] as String? ?? '';
      final timeB = b.data()['timeSlot'] as String? ?? '';
      return timeA.compareTo(timeB);
    });

    return appointments;
  }

  // Annuler libère le créneau. Impossible après la confirmation de présence.
  Future<void> cancelAppointment(String appointmentId) async {
    final reference = _appointments.doc(appointmentId);
    await _ensurePatientSignedIn();

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(reference);

      if (snapshot.data()?['status'] != 'confirmed') {
        throw StateError('Only confirmed appointments can be cancelled.');
      }

      transaction.delete(reference);
    });
  }

  Future<String> checkInAppointment(String appointmentId) async {
    ClinicHours.ensureOpen();

    final appointmentReference = _appointments.doc(appointmentId);
    final ticketReference = _tickets.doc();

    return _firestore.runTransaction<String>((transaction) async {
      final appointmentSnapshot = await transaction.get(
        appointmentReference,
      );

      if (!appointmentSnapshot.exists) {
        throw StateError('Appointment not found.');
      }

      final appointment = appointmentSnapshot.data()!;

      if (appointment['status'] == 'checked_in') {
        final existingNumber = appointment['ticketNumber'] as String?;

        if (existingNumber != null) {
          return existingNumber;
        }

        throw StateError('Appointment already checked in.');
      }

      if (appointment['status'] != 'confirmed') {
        throw StateError('Appointment is not available for check-in.');
      }

      final doctorId = appointment['doctorId'] as String?;

      if (doctorId == null || doctorId.trim().isEmpty) {
        throw StateError('Doctor ID is missing from this appointment.');
      }

      final today = DateTime.now();
      final date = (appointment['date'] as Timestamp).toDate();

      if (date.year != today.year ||
          date.month != today.month ||
          date.day != today.day) {
        throw StateError('Ce rendez-vous n’est pas prévu aujourd’hui.');
      }

      final dayKey = '${today.year}-${today.month}-${today.day}';
      final doctorCounter = _counterForDoctor(doctorId);
      final counterSnapshot = await transaction.get(doctorCounter);

      // La numérotation repart à 1 chaque jour.
      final currentNumber = counterSnapshot.data()?['day'] == dayKey
          ? (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 0
          : 0;

      final nextNumber = currentNumber + 1;
      final ticketNumber = 'A${nextNumber.toString().padLeft(3, '0')}';

      final patientName =
          appointment['patientName'] as String? ?? '';

      final allowNameAnnouncement =
          appointment['allowNameAnnouncement'] as bool? ?? false;

      final publicPatientName = allowNameAnnouncement
          ? (appointment['publicPatientName'] as String? ??
          _extractFirstName(patientName))
          : null;

      transaction.set(doctorCounter, {
        'lastNumber': nextNumber,
        'day': dayKey,
        'doctorId': doctorId,
        'doctorName': appointment['doctorName'],
      });

      transaction.set(ticketReference, {
        'number': ticketNumber,
        'service': appointment['specialtyName'],
        'status': 'En attente',
        'createdAt': Timestamp.now(),
        'doctorId': doctorId,
        'doctorName': appointment['doctorName'],
        'appointmentId': appointmentId,
        'patientName': patientName,
        'publicPatientName': publicPatientName,
        'allowNameAnnouncement': allowNameAnnouncement,
        'timeSlot': appointment['timeSlot'],
        'priority': false,
      });

      transaction.update(appointmentReference, {
        'status': 'checked_in',
        'ticketId': ticketReference.id,
        'ticketNumber': ticketNumber,
        'checkedInAt': FieldValue.serverTimestamp(),
      });

      return ticketNumber;
    });
  }

  // Journées passées : les tickets et les rendez-vous jamais confirmés sont
  // supprimés. Exécuté à l'ouverture d'une spécialité.
  Future<void> cleanupPastDays(String specialtyId) async {
    final now = DateTime.now();
    final today = Timestamp.fromDate(DateTime(now.year, now.month, now.day));

    try {
      final oldTickets =
          await _tickets.where('createdAt', isLessThan: today).get();

      for (final doc in oldTickets.docs) {
        await doc.reference.delete();
      }

      final oldAppointments =
          await _appointments.where('date', isLessThan: today).get();

      for (final doc in oldAppointments.docs) {
        final data = doc.data();

        if (data['specialtyId'] == specialtyId &&
            data['status'] == 'confirmed') {
          await doc.reference.delete();
        }
      }
    } catch (e) {
      // Sera réessayé à la prochaine ouverture.
      debugPrint('Cleanup error: $e');
    }
  }

  Future<void> markAppointmentAbsent(String appointmentId) async {
    ClinicHours.ensureOpen();

    final reference = _appointments.doc(appointmentId);

    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        throw StateError('Appointment not found.');
      }

      final appointment = snapshot.data()!;

      if (appointment['status'] != 'confirmed') {
        throw StateError(
          'Only confirmed appointments can be marked absent.',
        );
      }

      transaction.update(reference, {
        'status': 'absent',
        'absentAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
