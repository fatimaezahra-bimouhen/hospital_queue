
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

  String selectedService = 'Consultation générale';

  bool isCallingNext = false;
  final Set<String> finishingTicketIds = {};

  final List<String> services = [
    'Consultation générale',
    'Pédiatrie',
    'Cardiologie',
    'Ophtalmologie',
    'Dermatologie',
    'ORL',
    'Gynécologie',
    'Dentisterie',
    'Analyses médicales',
  ];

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

  // Refresh the screen when Firestore data changes.
  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  // Return the sorting priority for each ticket status.
  int _statusOrder(String status) {
    switch (status) {
      case 'En cours':
        return 0;
      case 'En attente':
        return 1;
      case 'Terminé':
        return 2;
      default:
        return 3;
    }
  }

  // Call the next patient from Firestore.
  Future<void> _callNext() async {
    if (isCallingNext) return;

    setState(() {
      isCallingNext = true;
    });

    try {
      await queueService.callNext(
        service: selectedService,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le prochain patient a été appelé.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l’appel : $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCallingNext = false;
        });
      }
    }
  }

  // Finish the patient's consultation in Firestore.
  Future<void> _finishTicket(Ticket ticket) async {
    if (finishingTicketIds.contains(ticket.id)) return;

    setState(() {
      finishingTicketIds.add(ticket.id);
    });

    try {
      await queueService.finishTicket(ticket.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La consultation est terminée.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la clôture : $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          finishingTicketIds.remove(ticket.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTickets = queueService.tickets;

    final tickets = allTickets
        .where((ticket) => ticket.service == selectedService)
        .toList();

    final waitingTickets = tickets
        .where((ticket) => ticket.status == 'En attente')
        .toList();

    final currentTickets = tickets
        .where((ticket) => ticket.status == 'En cours')
        .toList();

    final finishedTickets = tickets
        .where((ticket) => ticket.status == 'Terminé')
        .toList();

    final sortedTickets = List<Ticket>.from(tickets)
      ..sort((a, b) {
        final order = _statusOrder(a.status)
            .compareTo(_statusOrder(b.status));

        if (order != 0) return order;

        return a.createdAt.compareTo(b.createdAt);
      });

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Espace Administration',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: _refresh,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF2563EB),
                    Color(0xFF1D4ED8),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Colors.white,
                    size: 35,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Tableau de bord',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Gérez les patients et les files d’attente.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Service médical',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedService,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Color(0xFF2563EB),
                  ),
                  items: services.map((service) {
                    return DropdownMenuItem<String>(
                      value: service,
                      child: Text(service),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedService = value;
                      });
                    }
                  },
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Vue d’ensemble',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildCounter(
                    'En attente',
                    waitingTickets.length,
                    Colors.orange,
                    Icons.hourglass_empty,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildCounter(
                    'En cours',
                    currentTickets.length,
                    Colors.blue,
                    Icons.person_search,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildCounter(
                    'Terminés',
                    finishedTickets.length,
                    Colors.green,
                    Icons.check_circle_outline,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            const Text(
              'Consultation en cours',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 12),

            if (currentTickets.isEmpty)
              _buildEmptyMessage(
                'Aucun patient en cours de consultation.',
              )
            else
              _buildCurrentTicket(currentTickets.first),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: currentTickets.isEmpty &&
                    waitingTickets.isNotEmpty &&
                    !isCallingNext
                    ? _callNext
                    : null,
                icon: isCallingNext
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.campaign_outlined),
                label: Text(
                  isCallingNext
                      ? 'Appel en cours...'
                      : 'Appeler le suivant',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.grey.shade600,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Liste des patients',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 5),

            Text(
              '${tickets.length} patient(s) dans $selectedService',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),

            if (sortedTickets.isEmpty)
              _buildEmptyMessage(
                'Aucun patient enregistré pour ce service.',
              )
            else
              ...sortedTickets.map(
                    (ticket) => _buildTicketCard(ticket),
              ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  // Build a statistics card.
  Widget _buildCounter(
      String title,
      int count,
      Color color,
      IconData icon,
      ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 4,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  // Build an empty-state message.
  Widget _buildEmptyMessage(String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline,
              color: Colors.grey,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build the current patient's ticket card.
  Widget _buildCurrentTicket(Ticket ticket) {
    final isFinishing = finishingTicketIds.contains(ticket.id);

    return Card(
      color: const Color(0xFFDBEAFE),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 28,
              backgroundColor: Color(0xFF2563EB),
              child: Icon(
                Icons.person,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 15),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ticket actuel',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    ticket.number,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  Text(
                    ticket.service,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),

            IconButton(
              tooltip: 'Terminer la consultation',
              onPressed: isFinishing
                  ? null
                  : () => _finishTicket(ticket),
              icon: isFinishing
                  ? const SizedBox(
                width: 25,
                height: 25,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
                  : const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 32,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build a ticket card with its current status.
  Widget _buildTicketCard(Ticket ticket) {
    Color statusColor;
    IconData statusIcon;

    if (ticket.status == 'En attente') {
      statusColor = Colors.orange;
      statusIcon = Icons.hourglass_empty;
    } else if (ticket.status == 'En cours') {
      statusColor = Colors.blue;
      statusIcon = Icons.person_search;
    } else {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
    }

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.12),
          child: Icon(
            Icons.person,
            color: statusColor,
          ),
        ),
        title: Text(
          ticket.number,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          ticket.service,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              statusIcon,
              color: statusColor,
              size: 20,
            ),
            const SizedBox(height: 3),
            Text(
              ticket.status,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
