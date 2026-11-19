class Ticket {
  final String id;
  final String number;
  final String service;
  final String status;
  final DateTime createdAt;

  Ticket({
    required this.id,
    required this.number,
    required this.service,
    required this.status,
    required this.createdAt,
  });
}