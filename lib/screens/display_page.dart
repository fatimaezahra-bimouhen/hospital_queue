
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/ticket.dart';
import '../services/queue_service.dart';

class DisplayPage extends StatefulWidget {
  const DisplayPage({super.key});

  @override
  State<DisplayPage> createState() => _DisplayPageState();
}

class _DisplayPageState extends State<DisplayPage> {
  final QueueService queueService = QueueService.instance;
  final FlutterTts flutterTts = FlutterTts();

  static const List<String> services = [
    'Tous les services',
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

  String selectedService = 'Tous les services';

  Set<String> previousCurrentTicketIds = {};

  String get formattedUpdateTime {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  @override
  void initState() {
    super.initState();

    previousCurrentTicketIds = queueService.tickets
        .where((ticket) => ticket.status == 'En cours')
        .map((ticket) => ticket.id)
        .toSet();

    _configureTts();

    queueService.addListener(_handleQueueUpdate);
  }

  Future<void> _configureTts() async {
    try {
      await flutterTts.setLanguage('fr-FR');
      await flutterTts.setSpeechRate(0.45);
      await flutterTts.setPitch(1.0);
      await flutterTts.setVolume(1.0);
      await flutterTts.awaitSpeakCompletion(true);
    } catch (e) {
      debugPrint('Erreur de configuration vocale : $e');
    }
  }

  String _ticketNumberForSpeech(String number) {
    const digits = {
      '0': 'zéro',
      '1': 'un',
      '2': 'deux',
      '3': 'trois',
      '4': 'quatre',
      '5': 'cinq',
      '6': 'six',
      '7': 'sept',
      '8': 'huit',
      '9': 'neuf',
    };

    return number.split('').map((character) {
      return digits[character] ?? character;
    }).join(', ');
  }

  Future<void> _announceCalls(List<Ticket> tickets) async {
    for (final ticket in tickets) {
      try {
        // Son de notification.
        await SystemSound.play(SystemSoundType.alert);

        await Future.delayed(const Duration(milliseconds: 500));

        // Annonce vocale en français.
        final spokenNumber = _ticketNumberForSpeech(ticket.number);

        final message =
            'Ticket $spokenNumber. '
            'Veuillez vous présenter au service ${ticket.service}.';

        await flutterTts.speak(message);
      } catch (e) {
        debugPrint('Erreur de notification : $e');
      }
    }
  }

  void _handleQueueUpdate() {
    if (!mounted) return;

    final currentTickets = queueService.tickets
        .where((ticket) => ticket.status == 'En cours')
        .toList();

    final currentIds = currentTickets
        .map((ticket) => ticket.id)
        .toSet();

    final newCalls = currentTickets
        .where(
          (ticket) => !previousCurrentTicketIds.contains(ticket.id),
    )
        .toList();

    previousCurrentTicketIds = currentIds;

    if (newCalls.isEmpty) return;

    // Notification visuelle.
    final ticketNumbers = newCalls
        .map((ticket) => ticket.number)
        .join(', ');

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.notifications_active,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Nouveau(x) appel(s) : $ticketNumbers. '
                      'Veuillez vous présenter !',
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF2563EB),
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
        ),
      );

    // Notification sonore et annonce vocale.
    unawaited(_announceCalls(newCalls));
  }

  @override
  void dispose() {
    queueService.removeListener(_handleQueueUpdate);
    unawaited(flutterTts.stop());
    super.dispose();
  }

  List<Ticket> get filteredTickets {
    final tickets = queueService.tickets;

    if (selectedService == 'Tous les services') {
      return tickets;
    }

    return tickets
        .where((ticket) => ticket.service == selectedService)
        .toList();
  }

  List<Ticket> get waitingTickets {
    return filteredTickets
        .where((ticket) => ticket.status == 'En attente')
        .toList();
  }

  List<Ticket> get currentTickets {
    return filteredTickets
        .where((ticket) => ticket.status == 'En cours')
        .toList();
  }

  List<Ticket> get finishedTickets {
    return filteredTickets
        .where((ticket) => ticket.status == 'Terminé')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: queueService,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: const Color(0xFFF1F5F9),
          appBar: AppBar(
            title: const Text(
              'Affichage des tickets',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.white,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),

                  _buildServiceSelector(),
                  const SizedBox(height: 24),

                  _buildSectionTitle(
                    'Patients actuellement appelés',
                    Icons.campaign,
                    const Color(0xFF2563EB),
                  ),
                  const SizedBox(height: 12),

                  if (currentTickets.isEmpty)
                    _buildEmptyCard('Aucun patient en consultation')
                  else
                    ...currentTickets.map(_buildCurrentCard),

                  const SizedBox(height: 24),

                  _buildSectionTitle(
                    'Patients en attente',
                    Icons.people_alt_outlined,
                    const Color(0xFFF59E0B),
                  ),
                  const SizedBox(height: 12),

                  if (waitingTickets.isEmpty)
                    _buildEmptyCard('Aucun patient en attente')
                  else
                    ...waitingTickets.map(_buildWaitingCard),

                  const SizedBox(height: 24),

                  _buildSectionTitle(
                    'Consultations terminées',
                    Icons.check_circle_outline,
                    const Color(0xFF16A34A),
                  ),
                  const SizedBox(height: 12),

                  if (finishedTickets.isEmpty)
                    _buildEmptyCard('Aucune consultation terminée')
                  else
                    ...finishedTickets.reversed.map(_buildFinishedCard),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF3B82F6),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.local_hospital,
            color: Colors.white,
            size: 35,
          ),
          const SizedBox(height: 12),

          const Text(
            'MyTicket - Tableau d’affichage',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Suivez votre tour en temps réel',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              _buildHeaderCount('En attente', waitingTickets.length),
              const SizedBox(width: 20),
              _buildHeaderCount('En cours', currentTickets.length),
              const SizedBox(width: 20),
              _buildHeaderCount('Terminés', finishedTickets.length),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              const Icon(
                Icons.update,
                color: Colors.white70,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Dernière mise à jour : $formattedUpdateTime',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCount(String label, int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildServiceSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DropdownButtonFormField<String>(
          initialValue: selectedService,
          decoration: const InputDecoration(
            labelText: 'Filtrer par service',
            prefixIcon: Icon(Icons.medical_services_outlined),
            border: OutlineInputBorder(),
          ),
          items: services.map((service) {
            return DropdownMenuItem(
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
    );
  }

  Widget _buildSectionTitle(
      String title,
      IconData icon,
      Color color,
      ) {
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentCard(Ticket ticket) {
    return Card(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFF2563EB),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Text(
              'VEUILLEZ VOUS PRÉSENTER',
              style: TextStyle(
                color: Color(0xFF2563EB),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),

            Text(
              ticket.number,
              style: const TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1D4ED8),
              ),
            ),

            Text(
              ticket.service,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF64748B),
              ),
            ),

            const SizedBox(height: 8),

            const Chip(
              label: Text('En cours'),
              avatar: Icon(
                Icons.volume_up,
                color: Colors.white,
                size: 17,
              ),
              backgroundColor: Color(0xFF2563EB),
              labelStyle: TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingCard(Ticket ticket) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFFFF7ED),
          child: Text(
            ticket.number,
            style: const TextStyle(
              color: Color(0xFFEA580C),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          ticket.service,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('En attente'),
        trailing: const Icon(
          Icons.access_time,
          color: Color(0xFFF59E0B),
        ),
      ),
    );
  }

  Widget _buildFinishedCard(Ticket ticket) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFDCFCE7),
          child: Icon(
            Icons.check,
            color: Colors.green.shade700,
          ),
        ),
        title: Text(
          ticket.number,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(ticket.service),
        trailing: const Text(
          'Terminé',
          style: TextStyle(
            color: Color(0xFF16A34A),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCard(String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            message,
            style: const TextStyle(
              color: Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}
