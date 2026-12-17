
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
    'Consultation gÃ©nÃ©rale',
    'PÃ©diatrie',
    'Cardiologie',
    'Ophtalmologie',
    'Dermatologie',
    'ORL',
    'GynÃ©cologie',
    'Dentisterie',
    'Analyses mÃ©dicales',
  ];

  static const Map<String, String> arabicServices = {
    'Tous les services': 'Ø¬Ù…ÙŠØ¹ Ø§Ù„Ø®Ø¯Ù…Ø§Øª',
    'Consultation gÃ©nÃ©rale': 'Ø§Ù„Ø·Ø¨ Ø§Ù„Ø¹Ø§Ù…',
    'PÃ©diatrie': 'Ø·Ø¨ Ø§Ù„Ø£Ø·ÙØ§Ù„',
    'Cardiologie': 'Ø·Ø¨ Ø§Ù„Ù‚Ù„Ø¨',
    'Ophtalmologie': 'Ø·Ø¨ Ø§Ù„Ø¹ÙŠÙˆÙ†',
    'Dermatologie': 'Ø·Ø¨ Ø§Ù„Ø¬Ù„Ø¯',
    'ORL': 'Ø§Ù„Ø£Ù†Ù ÙˆØ§Ù„Ø£Ø°Ù† ÙˆØ§Ù„Ø­Ù†Ø¬Ø±Ø©',
    'GynÃ©cologie': 'Ø·Ø¨ Ø§Ù„Ù†Ø³Ø§Ø¡',
    'Dentisterie': 'Ø·Ø¨ Ø§Ù„Ø£Ø³Ù†Ø§Ù†',
    'Analyses mÃ©dicales': 'Ø§Ù„ØªØ­Ø§Ù„ÙŠÙ„ Ø§Ù„Ø·Ø¨ÙŠØ©',
  };

  String selectedService = 'Tous les services';
  String selectedLanguage = 'fr';

  List<Doctor> doctors = [];

  Set<String> previousCurrentTicketIds = {};

  final List<Ticket> pendingAnnouncements = [];
  final Set<String> queuedAnnouncementIds = {};

  bool isAnnouncing = false;

  bool get isArabic => selectedLanguage == 'ar';

  String tr(String french, String arabic) {
    return isArabic ? arabic : french;
  }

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
      await _setTtsLanguage();
    } catch (e) {
      debugPrint('TTS configuration error: $e');
    }
  }

  Future<void> _setTtsLanguage() async {
    try {
      await flutterTts.setLanguage(
        isArabic ? 'ar-SA' : 'fr-FR',
      );
    } catch (e) {
      debugPrint('TTS language error: $e');
    }
  }

  Future<void> _changeLanguage(String language) async {
    if (selectedLanguage == language) return;

    setState(() {
      selectedLanguage = language;
    });

    await _setTtsLanguage();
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

  String _ticketNumberForSpeech(String number) {
    const frenchDigits = {
      '0': 'zÃ©ro',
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
      '0': 'ØµÙØ±',
      '1': 'ÙˆØ§Ø­Ø¯',
      '2': 'Ø§Ø«Ù†Ø§Ù†',
      '3': 'Ø«Ù„Ø§Ø«Ø©',
      '4': 'Ø£Ø±Ø¨Ø¹Ø©',
      '5': 'Ø®Ù…Ø³Ø©',
      '6': 'Ø³ØªØ©',
      '7': 'Ø³Ø¨Ø¹Ø©',
      '8': 'Ø«Ù…Ø§Ù†ÙŠØ©',
      '9': 'ØªØ³Ø¹Ø©',
    };

    final digits = isArabic ? arabicDigits : frenchDigits;

    return number.split('').map((character) {
      return digits[character] ?? character;
    }).join(', ');
  }

  String _buildAnnouncement(Ticket ticket) {
    final spokenNumber =
    _ticketNumberForSpeech(ticket.number);

    final firstName = ticket.allowNameAnnouncement
        ? (ticket.publicPatientName ?? '').trim()
        : '';

    final doctor = _doctorForTicket(ticket);
    final doctorName =
        doctor?.fullName ?? ticket.doctorName ?? '';
    final roomNumber = _roomNumberForTicket(ticket);

    if (isArabic) {
      final patient = firstName.isNotEmpty
          ? '$firstNameØŒ '
          : '';

      if (doctorName.isEmpty) {
        return '$patientØ±Ù‚Ù… Ø§Ù„ØªØ°ÙƒØ±Ø© $spokenNumber. '
            'Ø§Ù„Ù…Ø±Ø¬Ùˆ Ø§Ù„ØªÙˆØ¬Ù‡ Ø¥Ù„Ù‰ Ù…ØµÙ„Ø­Ø© '
            '${ticket.service}.';
      }

      return '$patientØ±Ù‚Ù… Ø§Ù„ØªØ°ÙƒØ±Ø© $spokenNumber. '
          'Ø§Ù„Ù…Ø±Ø¬Ùˆ Ø§Ù„ØªÙˆØ¬Ù‡ Ø¥Ù„Ù‰ Ø§Ù„Ø·Ø¨ÙŠØ¨ $doctorNameØŒ '
          'Ø§Ù„Ù‚Ø§Ø¹Ø© Ø±Ù‚Ù… $roomNumber.';
    }

    final patient = firstName.isNotEmpty
        ? '$firstName, '
        : '';

    if (doctorName.isEmpty) {
      return '${patient}ticket $spokenNumber. '
          'Veuillez vous prÃ©senter au service '
          '${ticket.service}.';
    }

    return '${patient}ticket $spokenNumber. '
        'Veuillez vous prÃ©senter chez le docteur '
        '$doctorName, salle $roomNumber.';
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
          await _setTtsLanguage();

          await SystemSound.play(SystemSoundType.alert);

          await Future.delayed(
            const Duration(milliseconds: 500),
          );

          if (!mounted) break;

          await flutterTts.speak(
            _buildAnnouncement(ticket),
          );
        } catch (e) {
          debugPrint('Announcement error: $e');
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

    if (newCalls.isEmpty) return;

    final ticketNumbers = newCalls
        .map((ticket) => ticket.number)
        .join(', ');

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'New call(s): $ticketNumbers. Please come forward!',
              'Ù†Ø¯Ø§Ø¡ Ø¬Ø¯ÙŠØ¯: $ticketNumbers. Ø§Ù„Ù…Ø±Ø¬Ùˆ Ø§Ù„ØªÙˆØ¬Ù‡ Ø¥Ù„Ù‰ Ù…ÙƒØ§Ù† Ø§Ù„Ø§Ø³ØªØ´Ø§Ø±Ø©!',
            ),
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
      return queueService.tickets;
    }

    return queueService.tickets
        .where((ticket) => ticket.service == selectedService)
        .toList();
  }

  List<Ticket> get waitingTickets {
    return filteredTickets
        .where((ticket) => ticket.status == 'En attente')
        .toList();
  }

  List<Ticket> get currentTickets {
    return queueService.tickets
        .where((ticket) => ticket.status == 'En cours')
        .toList();
  }

  List<Ticket> get finishedTickets {
    return filteredTickets
        .where((ticket) => ticket.status == 'TerminÃ©')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: queueService,
      builder: (context, child) {
        return Directionality(
          textDirection:
          isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: const Color(0xFFF1F5F9),
            appBar: AppBar(
              title: Text(
                tr('MyTicket - Display board', 'MyTicket - Ø´Ø§Ø´Ø© Ø§Ù„Ù†Ø¯Ø§Ø¡'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              backgroundColor: Colors.white,
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                  ),
                  child: Center(
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'fr',
                          label: Text('FR'),
                        ),
                        ButtonSegment(
                          value: 'ar',
                          label: Text('AR'),
                        ),
                      ],
                      selected: {selectedLanguage},
                      onSelectionChanged: (selection) {
                        _changeLanguage(selection.first);
                      },
                      showSelectedIcon: false,
                    ),
                  ),
                ),
              ],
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
                      tr('Current calls', 'Ø§Ù„Ù†Ø¯Ø§Ø¡Ø§Øª Ø§Ù„Ø­Ø§Ù„ÙŠØ©'),
                      Icons.campaign,
                      const Color(0xFF2563EB),
                    ),
                    const SizedBox(height: 12),

                    if (currentTickets.isEmpty)
                      _buildEmptyCard(
                        tr(
                          'No current calls',
                          'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù†Ø¯Ø§Ø¡Ø§Øª Ø­Ø§Ù„ÙŠØ§Ù‹',
                        ),
                      )
                    else
                      _buildCurrentCallsGrid(),

                    const SizedBox(height: 24),

                    _buildSectionTitle(
                      tr(
                        'Waiting patients',
                        'Ø§Ù„Ù…Ø±Ø¶Ù‰ ÙÙŠ Ø§Ù„Ø§Ù†ØªØ¸Ø§Ø±',
                      ),
                      Icons.people_alt_outlined,
                      const Color(0xFFF59E0B),
                    ),
                    const SizedBox(height: 12),

                    if (waitingTickets.isEmpty)
                      _buildEmptyCard(
                        tr(
                          'No patient waiting',
                          'Ù„Ø§ ÙŠÙˆØ¬Ø¯ Ù…Ø±Ø¶Ù‰ ÙÙŠ Ø§Ù„Ø§Ù†ØªØ¸Ø§Ø±',
                        ),
                      )
                    else
                      ...waitingTickets.map(_buildWaitingCard),

                    const SizedBox(height: 24),

                    _buildSectionTitle(
                      tr(
                        'Completed consultations',
                        'Ø§Ù„Ø§Ø³ØªØ´Ø§Ø±Ø§Øª Ø§Ù„Ù…Ù†ØªÙ‡ÙŠØ©',
                      ),
                      Icons.check_circle_outline,
                      const Color(0xFF16A34A),
                    ),
                    const SizedBox(height: 12),

                    if (finishedTickets.isEmpty)
                      _buildEmptyCard(
                        tr(
                          'No completed consultation',
                          'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø§Ø³ØªØ´Ø§Ø±Ø§Øª Ù…Ù†ØªÙ‡ÙŠØ©',
                        ),
                      )
                    else
                      ...finishedTickets.reversed
                          .map(_buildFinishedCard),
                  ],
                ),
              ),
            ),
          ),
        );
      },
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

          Text(
            tr(
              'MyTicket - Display board',
              'MyTicket - Ù„ÙˆØ­Ø© Ø¹Ø±Ø¶ Ø§Ù„ØªØ°Ø§ÙƒØ±',
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            tr(
              'Follow your turn in real time',
              'ØªØ§Ø¨Ø¹ Ø¯ÙˆØ±Ùƒ ÙÙŠ Ø§Ù„ÙˆÙ‚Øª Ø§Ù„Ø­Ù‚ÙŠÙ‚ÙŠ',
            ),
            style: const TextStyle(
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
                tr('Waiting', 'Ø§Ù†ØªØ¸Ø§Ø±'),
                waitingTickets.length,
              ),
              _buildHeaderCount(
                tr('In progress', 'Ù‚ÙŠØ¯ Ø§Ù„Ø§Ø³ØªØ´Ø§Ø±Ø©'),
                currentTickets.length,
              ),
              _buildHeaderCount(
                tr('Finished', 'Ù…Ù†ØªÙ‡ÙŠØ©'),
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
                tr(
                  'Last update: $formattedUpdateTime',
                  'Ø¢Ø®Ø± ØªØ­Ø¯ÙŠØ«: $formattedUpdateTime',
                ),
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
          decoration: InputDecoration(
            labelText: tr(
              'Filter by service',
              'ØªØµÙÙŠØ© Ø­Ø³Ø¨ Ø§Ù„Ø®Ø¯Ù…Ø©',
            ),
            prefixIcon: const Icon(
              Icons.medical_services_outlined,
            ),
            border: const OutlineInputBorder(),
          ),
          items: services.map((service) {
            return DropdownMenuItem(
              value: service,
              child: Text(
                isArabic
                    ? (arabicServices[service] ?? service)
                    : service,
              ),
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

    final serviceName = isArabic
        ? (arabicServices[ticket.service] ?? ticket.service)
        : ticket.service;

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
            Text(
              tr(
                'PLEASE COME FORWARD',
                'Ø§Ù„Ù…Ø±Ø¬Ùˆ Ø§Ù„ØªÙˆØ¬Ù‡ Ø§Ù„Ø¢Ù†',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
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
              serviceName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                color: Color(0xFF64748B),
              ),
            ),

            if (doctorName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${tr('Doctor', 'Ø§Ù„Ø·Ø¨ÙŠØ¨')}: $doctorName',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const SizedBox(height: 6),

            Text(
              tr(
                'Room $roomNumber',
                'Ø§Ù„Ù‚Ø§Ø¹Ø© Ø±Ù‚Ù… $roomNumber',
              ),
              style: const TextStyle(
                fontSize: 18,
                color: Color(0xFF2563EB),
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Chip(
              label: Text(
                tr('In progress', 'Ù‚ÙŠØ¯ Ø§Ù„Ø§Ø³ØªØ´Ø§Ø±Ø©'),
              ),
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
          isArabic
              ? (arabicServices[ticket.service] ??
              ticket.service)
              : ticket.service,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          tr('Waiting', 'ÙÙŠ Ø§Ù„Ø§Ù†ØªØ¸Ø§Ø±'),
        ),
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
        subtitle: Text(
          isArabic
              ? (arabicServices[ticket.service] ??
              ticket.service)
              : ticket.service,
        ),
        trailing: Text(
          tr('Finished', 'Ù…Ù†ØªÙ‡ÙŠØ©'),
          style: const TextStyle(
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
