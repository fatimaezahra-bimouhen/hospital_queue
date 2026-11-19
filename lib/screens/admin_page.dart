

import 'package:flutter/material.dart';
import '../models/ticket.dart';
import '../services/queue_service.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final QueueService queueService = QueueService.instance;

  @override
  void initState() {
    super.initState();
    queueService.addListener(_refresh);
  }

  @override
  void dispose() {
    queueService.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final tickets = queueService.tickets;

    final waitingTickets = tickets
        .where((ticket) => ticket.status == 'En attente')
        .toList();

    final currentTicket = tickets
        .where((ticket) => ticket.status == 'En cours')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Administration'),
        backgroundColor: Colors.white,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gestion de la file d’attente',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: _buildCounter(
                    'En attente',
                    waitingTickets.length,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildCounter(
                    'En cours',
                    currentTicket.length,
                    Colors.blue,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: currentTicket.isEmpty &&
                    waitingTickets.isNotEmpty
                    ? () {
                  queueService.callNext();
                }
                    : null,
                icon: const Icon(Icons.campaign),
                label: const Text('Appeler le suivant'),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Liste des patients',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: tickets.isEmpty
                  ? const Center(
                child: Text(
                  'Aucun patient pour le moment.',
                ),
              )
                  : ListView.builder(
                itemCount: tickets.length,
                itemBuilder: (context, index) {
                  final ticket = tickets[index];

                  return _buildTicketCard(ticket);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCounter(
      String title,
      int count,
      Color color,
      ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketCard(Ticket ticket) {
    return Card(
      child: ListTile(
        leading: const Icon(
          Icons.person,
          color: Colors.blue,
          size: 30,
        ),
        title: Text(
          ticket.number,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${ticket.service} • ${ticket.status}',
        ),
        trailing: ticket.status == 'En cours'
            ? IconButton(
          icon: const Icon(
            Icons.check_circle,
            color: Colors.green,
          ),
          tooltip: 'Terminer la consultation',
          onPressed: () {
            queueService.finishTicket(ticket.id);
          },
        )
            : null,
      ),
    );
  }
}
