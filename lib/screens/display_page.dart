import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/doctor.dart';
import '../models/ticket.dart';
import '../services/doctor_service.dart';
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
    'Dermatologie',
  ];

  static const Map<String, String> arabicServices = {
    'Consultation générale': 'الطب العام',
    'Pédiatrie': 'طب الأطفال',
    'Cardiologie': 'أمراض القلب',
    'Dermatologie': 'الأمراض الجلدية',
  };

  String selectedService = 'Tous les services';

  List<Doctor> doctors = [];

  Set<String> previousCurrentTicketIds = {};

  final List<Ticket> pendingAnnouncements = [];
  final Set<String> queuedAnnouncementIds = {};

  bool isAnnouncing = false;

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
    _loadDoctors();

    queueService.addListener(_handleQueueUpdate);
  }

  Future<void> _loadDoctors() async {
    try {
      final loadedDoctors =
      await DoctorService.instance.getDoctors();

      loadedDoctors.sort(
            (a, b) => a.fullName.compareTo(b.fullName),
      );

      if (!mounted) return;

      setState(() {
        doctors = loadedDoctors;
      });
    } catch (e) {
      debugPrint('Error loading doctors: $e');
    }
  }

  Future<void> _configureTts() async {
    try {
      await flutterTts.setSpeechRate(0.43);
      await flutterTts.setPitch(1.0);
      await flutterTts.setVolume(1.0);
      await flutterTts.awaitSpeakCompletion(true);
      await flutterTts.setLanguage('fr-FR');
    } catch (e) {
      debugPrint('TTS configuration error: $e');
    }
  }

  Future<void> _setTtsLanguage(String language) async {
    try {
      await flutterTts.setLanguage(language);
    } catch (e) {
      debugPrint('TTS language error: $e');
    }
  }

  Doctor? _doctorForTicket(Ticket ticket) {
    for (final doctor in doctors) {
      if (ticket.doctorId != null &&
          doctor.id == ticket.doctorId) {
        return doctor;
      }

      if (ticket.doctorName != null &&
          doctor.fullName == ticket.doctorName) {
        return doctor;
      }
    }

    return null;
  }

  int _roomNumberForDoctor(Doctor? doctor) {
    if (doctor == null) return 1;

    final index = doctors.indexWhere(
          (item) => item.id == doctor.id,
    );

    return index < 0 ? 1 : index + 1;
  }

  int _roomNumberForTicket(Ticket ticket) {
    return _roomNumberForDoctor(_doctorForTicket(ticket));
  }

  String _ticketNumberForSpeech(
      String number, {
        required bool arabic,
      }) {
    const frenchDigits = {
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

    const arabicDigits = {
      '0': 'صفر',
      '1': 'واحد',
      '2': 'اثنان',
      '3': 'ثلاثة',
      '4': 'أربعة',
      '5': 'خمسة',
      '6': 'ستة',
      '7': 'سبعة',
      '8': 'ثمانية',
      '9': 'تسعة',
    };

    final digits = arabic ? arabicDigits : frenchDigits;

    return number.split('').map((character) {
      return digits[character] ?? character;
    }).join(', ');
  }

  String _buildFrenchAnnouncement(Ticket ticket) {
    final spokenNumber = _ticketNumberForSpeech(
      ticket.number,
      arabic: false,
    );

    final firstName = ticket.allowNameAnnouncement
        ? (ticket.publicPatientName ?? '').trim()
        : '';

    final patient = firstName.isNotEmpty
        ? '$firstName, '
        : '';

    final doctor = _doctorForTicket(ticket);
    final doctorName =
        doctor?.fullName ?? ticket.doctorName ?? '';

    final roomNumber = _roomNumberForTicket(ticket);

    if (doctorName.isEmpty) {
      return '$patient ticket $spokenNumber. '
          'Veuillez vous présenter au service '
          '${ticket.service}.';
    }

    return '$patient ticket $spokenNumber. '
        'Veuillez vous présenter chez le docteur '
        '$doctorName, salle $roomNumber.';
  }

  String _buildArabicAnnouncement(Ticket ticket) {
    final spokenNumber = _ticketNumberForSpeech(
      ticket.number,
      arabic: true,
    );

    final firstName = ticket.allowNameAnnouncement
        ? (ticket.publicPatientName ?? '').trim()
        : '';

    final patient = firstName.isNotEmpty
        ? '$firstName، '
        : '';

    final doctor = _doctorForTicket(ticket);
    final doctorName =
        doctor?.fullName ?? ticket.doctorName ?? '';

    final roomNumber = _roomNumberForTicket(ticket);

    if (doctorName.isEmpty) {
      final serviceName =
          arabicServices[ticket.service] ?? ticket.service;

      return '$patient التذكرة $spokenNumber. '
          'يُرجى التوجه إلى قسم $serviceName.';
    }

    return '$patient التذكرة $spokenNumber. '
        'يُرجى التوجه إلى الطبيب $doctorName، '
        'في القاعة رقم $roomNumber.';
  }

  Future<void> _speakBilingualAnnouncement(
      Ticket ticket,
      ) async {
    final frenchMessage = _buildFrenchAnnouncement(ticket);
    final arabicMessage = _buildArabicAnnouncement(ticket);

    await _setTtsLanguage('fr-FR');
    await flutterTts.speak(frenchMessage);

    if (!mounted) return;

    await Future.delayed(
      const Duration(milliseconds: 400),
    );

    await _setTtsLanguage('ar-SA');
    await flutterTts.speak(arabicMessage);

    await _setTtsLanguage('fr-FR');
  }

  void _addAnnouncements(List<Ticket> tickets) {
    for (final ticket in tickets) {
      if (queuedAnnouncementIds.contains(ticket.id)) {
        continue;
      }

      queuedAnnouncementIds.add(ticket.id);
      pendingAnnouncements.add(ticket);
    }

    if (pendingAnnouncements.isNotEmpty) {
      unawaited(_processAnnouncementQueue());
    }
  }

  Future<void> _processAnnouncementQueue() async {
    if (isAnnouncing) return;

    isAnnouncing = true;

    try {
      while (pendingAnnouncements.isNotEmpty && mounted) {
        final ticket = pendingAnnouncements.removeAt(0);

        try {
          await SystemSound.play(SystemSoundType.alert);

          await Future.delayed(
            const Duration(milliseconds: 500),
          );

          if (!mounted) break;

          await _speakBilingualAnnouncement(ticket);
        } catch (e) {
          debugPrint("Erreurs d’annonce: $e");
        }
      }
    } finally {
      isAnnouncing = false;

      if (pendingAnnouncements.isNotEmpty && mounted) {
        unawaited(_processAnnouncementQueue());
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
          (ticket) =>
      !previousCurrentTicketIds.contains(ticket.id),
    )
        .toList();

    previousCurrentTicketIds = currentIds;

    // Chaque écran n'annonce que la spécialité sélectionnée.
    if (selectedService != 'Tous les services') {
      newCalls.removeWhere((ticket) => ticket.service != selectedService);
    }

    if (newCalls.isEmpty) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Nouvel appel : veuillez vous présenter !',
          ),
          backgroundColor: const Color(0xFF2563EB),
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
        ),
      );

    _addAnnouncements(newCalls);
  }

  @override
  void dispose() {
    queueService.removeListener(_handleQueueUpdate);
    pendingAnnouncements.clear();
    unawaited(flutterTts.stop());
    super.dispose();
  }

  List<Ticket> get filteredTickets {
    if (selectedService == 'Tous les services') {
      return queueService.todayTickets;
    }

    return queueService.todayTickets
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

  bool _isFinishedStatus(String status) {
    return status == 'Terminé';
  }

  List<Ticket> get finishedTickets {
    return filteredTickets
        .where((ticket) => _isFinishedStatus(ticket.status))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedBuilder(
        animation: queueService,
        builder: (context, child) {
          return Scaffold(
            backgroundColor: const Color(0xFFF1F5F9),
            appBar: AppBar(
              title: const Text(
                "MyTicket - Écran d'affichage ",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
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
                      ' Appels en cours',
                      Icons.campaign,
                      const Color(0xFF2563EB),
                    ),
                    const SizedBox(height: 12),

                    if (currentTickets.isEmpty)
                      _buildEmptyCard('Aucun appel en cours')
                    else
                      _buildCurrentCallsGrid(),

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
                      ...finishedTickets.reversed
                          .map(_buildFinishedCard),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCurrentCallsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final columns = width >= 1100
            ? 3
            : width >= 650
            ? 2
            : 1;

        final cardWidth =
            (width - (12 * (columns - 1))) / columns;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: currentTickets.map((ticket) {
            return SizedBox(
              width: cardWidth,
              child: _buildCurrentCard(ticket),
            );
          }).toList(),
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
            "MyTicket - Écran d'affichage ",
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Suivez votre tour en temps réel',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 28,
            runSpacing: 12,
            children: [
              _buildHeaderCount(
                'En attente',
                waitingTickets.length,
              ),
              _buildHeaderCount(
                'En cours',
                currentTickets.length,
              ),
              _buildHeaderCount(
                'Terminé',
                finishedTickets.length,
              ),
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
                  fontSize: 13,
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
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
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
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Filtrer par spécialité',
            prefixIcon: Icon(
              Icons.medical_services_outlined,
            ),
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
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentCard(Ticket ticket) {
    final firstName = ticket.allowNameAnnouncement
        ? (ticket.publicPatientName ?? '').trim()
        : '';

    final doctor = _doctorForTicket(ticket);
    final doctorName =
        doctor?.fullName ?? ticket.doctorName ?? '';
    final roomNumber = _roomNumberForTicket(ticket);

    return Card(
      elevation: 3,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFF2563EB),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'VEUILLEZ VOUS PRÉSENTER',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF2563EB),
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 12),

            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                ticket.number,
                style: const TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1D4ED8),
                ),
              ),
            ),

            if (firstName.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                firstName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF334155),
                ),
              ),
            ],

            const SizedBox(height: 8),

            Text(
              ticket.service,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                color: Color(0xFF64748B),
              ),
            ),

            if (doctorName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Médecin : $doctorName',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const SizedBox(height: 6),

            Text(
              'Salle $roomNumber',
              style: const TextStyle(
                fontSize: 18,
                color: Color(0xFF2563EB),
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Chip(
              label: const Text('En cours'),
              avatar: const Icon(
                Icons.volume_up,
                color: Colors.white,
                size: 17,
              ),
              backgroundColor: const Color(0xFF2563EB),
              labelStyle: const TextStyle(
                color: Colors.white,
              ),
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
          child: FittedBox(
            child: Text(
              ticket.number,
              style: const TextStyle(
                color: Color(0xFFEA580C),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        title: Text(
          ticket.service,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text('${ticket.doctorName ?? ''} • En attente'),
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
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text('${ticket.service} • ${ticket.doctorName ?? ''}'),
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
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}
