
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ticket.dart';

class QueueService extends ChangeNotifier {
  QueueService._();

  static final QueueService instance = QueueService._();

  static const String _myTicketIdKey = 'myticket_current_ticket_id';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ticketsCollection =>
      _firestore.collection('tickets');

  DocumentReference<Map<String, dynamic>> get _counterDocument =>
      _firestore.collection('counters').doc('tickets');

  final List<Ticket> _tickets = [];

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _ticketsSubscription;

  Ticket? _myTicket;
  String? _myTicketId;

  Ticket? get myTicket => _myTicket;

  List<Ticket> get tickets => List.unmodifiable(_tickets);

  // Load tickets from Firestore and synchronize them across devices.
  Future<void> loadTickets() async {
    final prefs = await SharedPreferences.getInstance();

    _myTicketId = prefs.getString(_myTicketIdKey);

    // Remove old test data stored locally.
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

              return Ticket(
                id: doc.id,
                number: data['number'] as String,
                service: data['service'] as String,
                status: data['status'] as String,
                createdAt: createdAt is Timestamp
                    ? createdAt.toDate()
                    : DateTime.parse(createdAt.toString()),
              );
            }),
          );

        // Sort tickets by creation date.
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

  // Create a ticket with a unique sequential number using a transaction.
  Future<Ticket> createTicket({required String service}) async {
    final ticketDocument = _ticketsCollection.doc();

    final ticketNumber = await _firestore.runTransaction<int>(
          (transaction) async {
        final counterSnapshot = await transaction.get(_counterDocument);

        final currentNumber =
            (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 24;

        final nextNumber = currentNumber + 1;
        final createdAt = DateTime.now();

        transaction.set(_counterDocument, {
          'lastNumber': nextNumber,
        });

        transaction.set(ticketDocument, {
          'number': 'A${nextNumber.toString().padLeft(3, '0')}',
          'service': service,
          'status': 'En attente',
          'createdAt': Timestamp.fromDate(createdAt),
        });

        return nextNumber;
      },
    );

    final ticket = Ticket(
      id: ticketDocument.id,
      number: 'A${ticketNumber.toString().padLeft(3, '0')}',
      service: service,
      status: 'En attente',
      createdAt: DateTime.now(),
    );

    _myTicket = ticket;
    _myTicketId = ticket.id;

    await _saveMyTicketId();

    notifyListeners();

    return ticket;
  }

  // Call the next patient for the selected service.
  Future<void> callNext({String? service}) async {
    final lockId = Uri.encodeComponent(service ?? 'all');

    final lockDocument = _firestore
        .collection('queue_locks')
        .doc(lockId);

    Query<Map<String, dynamic>> waitingQuery = _ticketsCollection
        .where('status', isEqualTo: 'En attente');

    if (service != null) {
      waitingQuery = waitingQuery.where(
        'service',
        isEqualTo: service,
      );
    }

    final waitingSnapshot = await waitingQuery.get();

    if (waitingSnapshot.docs.isEmpty) return;

    final waitingTickets = waitingSnapshot.docs.toList()
      ..sort((a, b) {
        final dateA = (a.data()['createdAt'] as Timestamp).toDate();
        final dateB = (b.data()['createdAt'] as Timestamp).toDate();

        return dateA.compareTo(dateB);
      });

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
          currentSnapshot.data()?['status'] == 'En cours') {
        return;
      }

      final ticketSnapshot = await transaction.get(
        nextTicket.reference,
      );

      if (!ticketSnapshot.exists ||
          ticketSnapshot.data()?['status'] != 'En attente') {
        return;
      }

      transaction.update(nextTicket.reference, {
        'status': 'En cours',
      });

      transaction.set(lockDocument, {
        'currentTicketId': nextTicket.id,
      });
    });
  }

  // Finish a patient's consultation.
  Future<void> finishTicket(String id) async {
    final ticketDocument = _ticketsCollection.doc(id);

    await _firestore.runTransaction<void>((transaction) async {
      final ticketSnapshot = await transaction.get(ticketDocument);

      if (!ticketSnapshot.exists) return;

      final ticketData = ticketSnapshot.data()!;
      final service = ticketData['service'] as String;

      final lockId = Uri.encodeComponent(service);

      final lockDocument = _firestore
          .collection('queue_locks')
          .doc(lockId);

      final lockSnapshot = await transaction.get(lockDocument);

      transaction.update(ticketDocument, {
        'status': 'Terminé',
      });

      if (lockSnapshot.data()?['currentTicketId'] == id) {
        transaction.set(lockDocument, {
          'currentTicketId': null,
        });
      }
    });
  }

  // Update the current patient's ticket using the latest Firestore data.
  void _updateMyTicket() {
    if (_myTicketId == null) {
      _myTicket = null;
      return;
    }

    final index = _tickets.indexWhere(
          (ticket) => ticket.id == _myTicketId,
    );

    _myTicket = index == -1 ? null : _tickets[index];
  }
}
