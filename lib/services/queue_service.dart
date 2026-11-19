

import 'package:flutter/foundation.dart';
import '../models/ticket.dart';

class QueueService extends ChangeNotifier {
  QueueService._();

  static final QueueService instance = QueueService._();
  Ticket? _myTicket;

  Ticket? get myTicket => _myTicket;
  int _nextTicketNumber = 25;

  final List<Ticket> _tickets = [];

  List<Ticket> get tickets => List.unmodifiable(_tickets);

  Ticket createTicket({required String service}) {
    final number = _nextTicketNumber++;

    final ticket = Ticket(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      number: 'A${number.toString().padLeft(3, '0')}',
      service: service,
      status: 'En attente',
      createdAt: DateTime.now(),
    );

    _tickets.add(ticket);
    _myTicket = ticket;
    notifyListeners();

    return ticket;
  }

  void callNext() {
    final index = _tickets.indexWhere(
          (ticket) => ticket.status == 'En attente',
    );

    if (index == -1) return;

    final oldTicket = _tickets[index];

    _tickets[index] = Ticket(
      id: oldTicket.id,
      number: oldTicket.number,
      service: oldTicket.service,
      status: 'En cours',
      createdAt: oldTicket.createdAt,
    );

    notifyListeners();
  }

  void finishTicket(String id) {
    final index = _tickets.indexWhere(
          (ticket) => ticket.id == id,
    );

    if (index == -1) return;

    final oldTicket = _tickets[index];

    _tickets[index] = Ticket(
      id: oldTicket.id,
      number: oldTicket.number,
      service: oldTicket.service,
      status: 'Terminé',
      createdAt: oldTicket.createdAt,
    );

    notifyListeners();
  }
}
