
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ticket.dart';
import 'clinic_hours.dart';

class QueueService extends ChangeNotifier {
  QueueService._();

  static final QueueService instance = QueueService._();

  static const String _myTicketIdKey = 'myticket_current_ticket_id';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ticketsCollection =>
      _firestore.collection('tickets');

  DocumentReference<Map<String, dynamic>> get _counterDocument =>
      _firestore.collection('counters').doc('tickets');

  DocumentReference<Map<String, dynamic>> _counterForDoctor(
      String doctorId,
      ) {
    final safeDoctorId = Uri.encodeComponent(doctorId);

    return _firestore.collection('counters').doc('doctor_$safeDoctorId');
  }

  final List<Ticket> _tickets = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _ticketsSubscription;

  Ticket? _myTicket;
  String? _myTicketId;

  // Rendez-vous réservés depuis ce téléphone.
  static const String _myAppointmentsKey = 'myticket_appointment_ids';
  List<String> _myAppointmentIds = [];

  Ticket? get myTicket => _myTicket;

  List<Ticket> get tickets => List.unmodifiable(_tickets);

  // La file d'attente ne concerne que les tickets du jour.
  List<Ticket> get todayTickets =>
      _tickets.where((ticket) => _isToday(ticket.createdAt)).toList();

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  List<String> get myAppointmentIds => List.unmodifiable(_myAppointmentIds);

  Future<void> unfollowAppointment(String appointmentId) async {
    final prefs = await SharedPreferences.getInstance();

    _myAppointmentIds =
        _myAppointmentIds.where((id) => id != appointmentId).toList();
    await prefs.setStringList(_myAppointmentsKey, _myAppointmentIds);
    notifyListeners();
  }

  // Suivre un rendez-vous : son ticket apparaîtra après le check-in.
  Future<void> followAppointment(String appointmentId) async {
    final prefs = await SharedPreferences.getInstance();

    _myAppointmentIds = {..._myAppointmentIds, appointmentId}.toList();
    await prefs.setStringList(_myAppointmentsKey, _myAppointmentIds);

    _updateMyTicket();
    notifyListeners();
  }

  String _extractFirstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.first;
  }

  // Load tickets from Firestore and synchronize them across devices.
  Future<void> loadTickets() async {
    final prefs = await SharedPreferences.getInstance();

    _myTicketId = prefs.getString(_myTicketIdKey);
    _myAppointmentIds = prefs.getStringList(_myAppointmentsKey) ?? [];

    await prefs.remove('myticket_tickets');
    await prefs.remove('myticket_next_number');

    await _ticketsSubscription?.cancel();

    _ticketsSubscription = _ticketsCollection.snapshots().listen(
          (snapshot) {
        _tickets
          ..clear()
          ..addAll(
            snapshot.docs.map((doc) {
              final data = doc.data();
              final createdAt = data['createdAt'];

              final DateTime ticketDate;
              if (createdAt is Timestamp) {
                ticketDate = createdAt.toDate();
              } else {
                ticketDate =
                    DateTime.tryParse(createdAt?.toString() ?? '') ??
                        DateTime.now();
              }

              final rawStatus =
                  data['status'] as String? ?? 'En attente';

              final normalizedStatus =
              (rawStatus == 'TerminÃ©' || rawStatus == 'TerminÃƒÂ©')
                  ? 'Terminé'
                  : rawStatus;

              return Ticket(
                id: doc.id,
                number: data['number'] as String? ?? '',
                service: data['service'] as String? ?? '',
                status: normalizedStatus,
                createdAt: ticketDate,
                doctorId: data['doctorId'] as String?,
                doctorName: data['doctorName'] as String?,
                appointmentId: data['appointmentId'] as String?,
                patientName: data['patientName'] as String?,
                publicPatientName:
                data['publicPatientName'] as String?,
                allowNameAnnouncement:
                data['allowNameAnnouncement'] as bool? ?? false,
                timeSlot: data['timeSlot'] as String?,
                priority: data['priority'] as bool? ?? false,
              );
            }),
          );

        _tickets.sort(
              (a, b) => a.createdAt.compareTo(b.createdAt),
        );

        _updateMyTicket();

        notifyListeners();
      },
      onError: (error) {
        debugPrint('Firestore error: $error');
      },
    );
  }

  // Save the current patient's ticket ID on this device.
  Future<void> _saveMyTicketId() async {
    final prefs = await SharedPreferences.getInstance();

    if (_myTicketId != null) {
      await prefs.setString(_myTicketIdKey, _myTicketId!);
    } else {
      await prefs.remove(_myTicketIdKey);
    }
  }

  // Create a ticket with a separate counter for each doctor.
  Future<Ticket> createTicket({
    required String service,
    String? doctorId,
    String? doctorName,
    String? patientName,
    String? publicPatientName,
    bool allowNameAnnouncement = false,
  }) async {
    final ticketDocument = _ticketsCollection.doc();

    final counterReference =
    doctorId != null && doctorId.isNotEmpty
        ? _counterForDoctor(doctorId)
        : _counterDocument;

    final createdAt = DateTime.now();

    final ticketNumber = await _firestore.runTransaction<int>(
          (transaction) async {
        final counterSnapshot = await transaction.get(counterReference);

        final currentNumber =
            (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 0;

        final nextNumber = currentNumber + 1;

        final firstName = allowNameAnnouncement
            ? (publicPatientName?.trim().isNotEmpty == true
            ? publicPatientName!.trim()
            : _extractFirstName(patientName ?? ''))
            : null;

        transaction.set(counterReference, {
          'lastNumber': nextNumber,
          'doctorId': doctorId,
          'doctorName': doctorName,
        });

        transaction.set(ticketDocument, {
          'number': 'A${nextNumber.toString().padLeft(3, '0')}',
          'service': service,
          'status': 'En attente',
          'createdAt': Timestamp.fromDate(createdAt),
          'doctorId': doctorId,
          'doctorName': doctorName,
          'patientName': patientName,
          'publicPatientName': firstName,
          'allowNameAnnouncement': allowNameAnnouncement,
        });

        return nextNumber;
      },
    );

    final firstName = allowNameAnnouncement
        ? (publicPatientName?.trim().isNotEmpty == true
        ? publicPatientName!.trim()
        : _extractFirstName(patientName ?? ''))
        : null;

    final ticket = Ticket(
      id: ticketDocument.id,
      number: 'A${ticketNumber.toString().padLeft(3, '0')}',
      service: service,
      status: 'En attente',
      createdAt: createdAt,
      doctorId: doctorId,
      doctorName: doctorName,
      patientName: patientName,
      publicPatientName: firstName,
      allowNameAnnouncement: allowNameAnnouncement,
    );

    _myTicket = ticket;
    _myTicketId = ticket.id;

    await _saveMyTicketId();

    notifyListeners();

    return ticket;
  }

  // Call the next patient for a doctor or a legacy service queue.
  Future<void> callNext({
    String? service,
    String? doctorId,
  }) async {
    ClinicHours.ensureOpen();

    final lockId = doctorId != null
        ? 'doctor_${Uri.encodeComponent(doctorId)}'
        : Uri.encodeComponent(service ?? 'all');

    final lockDocument =
    _firestore.collection('queue_locks').doc(lockId);

    Query<Map<String, dynamic>> waitingQuery =
    _ticketsCollection.where(
      'status',
      isEqualTo: 'En attente',
    );

    if (doctorId != null) {
      waitingQuery =
          waitingQuery.where('doctorId', isEqualTo: doctorId);
    } else if (service != null) {
      waitingQuery =
          waitingQuery.where('service', isEqualTo: service);
    }

    final waitingSnapshot = await waitingQuery.get();

    if (waitingSnapshot.docs.isEmpty) return;

    final waitingTickets = waitingSnapshot.docs.where((doc) {
      return _isToday((doc.data()['createdAt'] as Timestamp).toDate());
    }).toList()
      ..sort((a, b) => Ticket.compareQueue(_queueEntry(a), _queueEntry(b)));

    if (waitingTickets.isEmpty) return;

    final nextTicket = waitingTickets.first;

    await _firestore.runTransaction<void>((transaction) async {
      final lockSnapshot = await transaction.get(lockDocument);

      final currentTicketId =
      lockSnapshot.data()?['currentTicketId'] as String?;

      DocumentSnapshot<Map<String, dynamic>>? currentSnapshot;

      if (currentTicketId != null) {
        currentSnapshot = await transaction.get(
          _ticketsCollection.doc(currentTicketId),
        );
      }

      if (currentSnapshot != null &&
          currentSnapshot.exists &&
          currentSnapshot.data()?['status'] == 'En cours' &&
          _isToday(
            (currentSnapshot.data()!['createdAt'] as Timestamp).toDate(),
          )) {
        return;
      }

      final ticketSnapshot =
      await transaction.get(nextTicket.reference);

      if (!ticketSnapshot.exists ||
          ticketSnapshot.data()?['status'] != 'En attente') {
        return;
      }

      transaction.update(
        nextTicket.reference,
        {'status': 'En cours'},
      );

      transaction.set(
        lockDocument,
        {'currentTicketId': nextTicket.id},
      );
    });
  }

  Ticket _queueEntry(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();

    return Ticket(
      id: doc.id,
      number: data['number'] as String? ?? '',
      service: data['service'] as String? ?? '',
      status: data['status'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      timeSlot: data['timeSlot'] as String?,
      priority: data['priority'] as bool? ?? false,
    );
  }

  // Une urgence passe avant les autres patients en attente.
  Future<void> setPriority(String id, bool priority) async {
    ClinicHours.ensureOpen();
    await _ticketsCollection.doc(id).update({'priority': priority});
  }

  // Finish a patient's consultation and release the correct queue.
  Future<void> finishTicket(String id) async {
    ClinicHours.ensureOpen();

    final ticketDocument = _ticketsCollection.doc(id);

    await _firestore.runTransaction<void>((transaction) async {
      final ticketSnapshot = await transaction.get(ticketDocument);

      if (!ticketSnapshot.exists) return;

      final ticketData = ticketSnapshot.data()!;
      final doctorId = ticketData['doctorId'] as String?;
      final service = ticketData['service'] as String? ?? '';

      final lockId = doctorId != null && doctorId.isNotEmpty
          ? 'doctor_${Uri.encodeComponent(doctorId)}'
          : Uri.encodeComponent(service);

      final lockDocument =
      _firestore.collection('queue_locks').doc(lockId);

      final lockSnapshot = await transaction.get(lockDocument);

      transaction.update(
        ticketDocument,
        {'status': 'Terminé'},
      );

      if (lockSnapshot.data()?['currentTicketId'] == id) {
        transaction.set(
          lockDocument,
          {'currentTicketId': null},
        );
      }
    });
  }

  // Update the current patient's ticket using the latest Firestore data.
  void _updateMyTicket() {
    final followed = todayTickets
        .where((ticket) => _myAppointmentIds.contains(ticket.appointmentId))
        .toList();

    if (followed.isNotEmpty) {
      _myTicket = followed.firstWhere(
            (ticket) => ticket.status != 'Terminé',
        orElse: () => followed.last,
      );
      return;
    }

    if (_myTicketId == null) {
      _myTicket = null;
      return;
    }

    final index = _tickets.indexWhere(
          (ticket) => ticket.id == _myTicketId,
    );

    // Un ticket d'un jour passé n'est plus valable.
    _myTicket = index == -1 || !_isToday(_tickets[index].createdAt)
        ? null
        : _tickets[index];
  }

  @override
  void dispose() {
    _ticketsSubscription?.cancel();
    super.dispose();
  }
}
