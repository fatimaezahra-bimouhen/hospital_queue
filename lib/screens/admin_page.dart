
import 'admin_calendar_page.dart';
import '../services/clinic_hours.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/doctor.dart';
import '../models/specialty.dart';
import '../models/ticket.dart';
import '../services/doctor_service.dart';
import '../services/appointment_service.dart';
import '../services/queue_service.dart';

const Color primaryColor = Color(0xFF2563EB);

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  List<Specialty> specialties = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSpecialties();
  }

  Future<void> _loadSpecialties() async {
    try {
      final result = await DoctorService.instance.getSpecialties();

      if (!mounted) return;

      setState(() {
        specialties = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Future<void> _seedDemoData() async {
    try {
      await DoctorService.instance.seedDemoDataIfMissing();
      await _loadSpecialties();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Données de démonstration initialisées'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: TextDirection.ltr, child: Scaffold(
      appBar: AppBar(
        title: const Text(
          'Espace Administration',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _loadSpecialties,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSpecialties,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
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
                    size: 38,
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
                    'Gestion des spécialités, médecins et rendez-vous',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Spécialités médicales',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${specialties.length}',
                  style: const TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (specialties.isEmpty)
              _EmptyCard(
                message: 'Aucune spécialité disponible',
                icon: Icons.medical_services_outlined,
              )
            else
              ...specialties.map(
                    (specialty) => _SpecialtyCard(
                  specialty: specialty,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SpecialtyDoctorsPage(
                          specialty: specialty,
                        ),
                      ),
                    );
                  },
                ),
              ),

            const SizedBox(height: 20),

            OutlinedButton.icon(
              onPressed: _seedDemoData,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Initialiser les données de démonstration'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TicketHistoryPage(),
                  ),
                );
              },
              icon: const Icon(Icons.confirmation_number_outlined),
              label: const Text('Tous les tickets'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );

  }
}

class _SpecialtyCard extends StatelessWidget {
  final Specialty specialty;
  final VoidCallback onTap;

  const _SpecialtyCard({
    required this.specialty,
    required this.onTap,
  });

  IconData _getIcon(String name) {
    final value = name.toLowerCase();

    if (value.contains('cardio')) return Icons.favorite;
    if (value.contains('pédiatr') || value.contains('pediatr')) {
      return Icons.child_care;
    }
    if (value.contains('dermato')) return Icons.face;
    if (value.contains('ophtalmo')) return Icons.visibility;
    if (value.contains('dent')) return Icons.health_and_safety;
    if (value.contains('orl')) return Icons.hearing;
    if (value.contains('gyn')) return Icons.pregnant_woman;
    if (value.contains('analys')) return Icons.biotech;

    return Icons.medical_services;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: SizedBox(
          height: 105,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _getIcon(specialty.name),
                    color: primaryColor,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        specialty.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        specialty.description.isEmpty
                            ? 'Gestion de la spécialité'
                            : specialty.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: primaryColor,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SpecialtyDoctorsPage extends StatefulWidget {
  final Specialty specialty;

  const SpecialtyDoctorsPage({
    super.key,
    required this.specialty,
  });

  @override
  State<SpecialtyDoctorsPage> createState() =>
      _SpecialtyDoctorsPageState();
}

class _SpecialtyDoctorsPageState extends State<SpecialtyDoctorsPage> {
  List<Doctor> doctors = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> appointments = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    AppointmentService.instance.cleanupPastDays(widget.specialty.id);
    _loadDoctors();
  }

  Future<void> _loadDoctors() async {
    try {
      final results = await Future.wait([
        DoctorService.instance.getDoctorsBySpecialty(
          widget.specialty.id,
        ),
        AppointmentService.instance.getAppointmentsForDate(
          DateTime.now(),
        ),
      ]);

      if (!mounted) return;

      setState(() {
        doctors = results[0] as List<Doctor>;
        appointments = results[1]
        as List<QueryDocumentSnapshot<Map<String, dynamic>>>;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  Future<void> _addDoctor() async {
    var name = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.ltr,
        child: AlertDialog(
          title: const Text('Ajouter un médecin'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Nom du médecin'),
            onChanged: (value) => name = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ajouter'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || name.trim().isEmpty || !mounted) return;

    try {
      ClinicHours.ensureOpen();
      await DoctorService.instance.addDoctor(
        Doctor(
          id: '',
          fullName: name.trim(),
          specialtyIds: [widget.specialty.id],
        ),
      );
      await _loadDoctors();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  int _appointmentCount(String doctorId) {
    return appointments.where((appointment) {
      return appointment.data()['doctorId'] == doctorId;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: TextDirection.ltr, child: Scaffold(
      appBar: AppBar(
        title: Text(widget.specialty.name),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addDoctor,
        icon: const Icon(Icons.person_add),
        label: const Text('Ajouter un médecin'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadDoctors,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Médecins - ${widget.specialty.name}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Sélectionnez un médecin pour gérer ses rendez-vous',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 18),

            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (doctors.isEmpty)
              const _EmptyCard(
                message: 'Aucun médecin dans cette spécialité',
                icon: Icons.person_off_outlined,
              )
            else
              ...doctors.map((doctor) {
                final count = _appointmentCount(doctor.id);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(15),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DoctorManagementPage(
                            doctor: doctor,
                            specialty: widget.specialty,
                          ),
                        ),
                      );
                    },
                    child: SizedBox(
                      height: 105,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 27,
                              backgroundColor: Color(0xFFDBEAFE),
                              child: Icon(
                                Icons.person,
                                color: primaryColor,
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    doctor.fullName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$count rendez-vous aujourd’hui',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios,
                              color: primaryColor,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    ));
  }
}

class DoctorManagementPage extends StatefulWidget {
  final Doctor doctor;
  final Specialty specialty;

  const DoctorManagementPage({
    super.key,
    required this.doctor,
    required this.specialty,
  });

  @override
  State<DoctorManagementPage> createState() =>
      _DoctorManagementPageState();
}

class _DoctorManagementPageState extends State<DoctorManagementPage> {
  final QueueService queueService = QueueService.instance;
  final AppointmentService appointmentService =
      AppointmentService.instance;

  List<QueryDocumentSnapshot<Map<String, dynamic>>> appointments = [];

  bool isLoading = true;
  bool isCallingNext = false;

  final Set<String> processingIds = {};
  final Set<String> finishingIds = {};

  @override
  void initState() {
    super.initState();
    queueService.addListener(_refresh);
    _loadAppointments();
  }

  @override
  void dispose() {
    queueService.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _loadAppointments() async {
    try {
      final result = await appointmentService.getAppointmentsForDate(
        DateTime.now(),
      );

      if (!mounted) return;

      setState(() {
        appointments = result.where((appointment) {
          return appointment.data()['doctorId'] == widget.doctor.id;
        }).toList();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      _message('Erreur de chargement : $e');
    }
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _checkIn(
      QueryDocumentSnapshot<Map<String, dynamic>> appointment,
      ) async {
    if (processingIds.contains(appointment.id)) return;

    var code = '';
    final entered = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.ltr,
        child: AlertDialog(
          title: const Text('Code de réservation'),
          content: TextField(
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'MT-XXXXX-XXXXX'),
            onChanged: (value) => code = value,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Vérifier'),
            ),
          ],
        ),
      ),
    );

    if (entered != true || !mounted) return;

    setState(() => processingIds.add(appointment.id));

    try {
      final valid = await appointmentService.verifyBookingCode(
        appointment.id,
        code,
      );

      if (!valid) {
        _message('Code de réservation incorrect.');
        return;
      }

      final number = await appointmentService.checkInAppointment(
        appointment.id,
      );

      await _loadAppointments();

      _message('Présence confirmée. Ticket : $number');
    } catch (e) {
      _message('Erreur : $e');
    } finally {
      if (mounted) {
        setState(() => processingIds.remove(appointment.id));
      }
    }
  }

  Future<void> _markAbsent(
      QueryDocumentSnapshot<Map<String, dynamic>> appointment,
      ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(textDirection: TextDirection.ltr, child: AlertDialog(
        title: const Text('Confirmer l’absence'),
        content: const Text(
          'Voulez-vous vraiment marquer ce patient comme absent ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirmer'),
          ),
        ],
      )),
    );

    if (confirmed != true || !mounted) return;

    setState(() => processingIds.add(appointment.id));

    try {
      await appointmentService.markAppointmentAbsent(appointment.id);
      await _loadAppointments();

      _message('Patient marqué absent');
    } catch (e) {
      _message('Erreur : $e');
    } finally {
      if (mounted) {
        setState(() => processingIds.remove(appointment.id));
      }
    }
  }

  Future<void> _callNext() async {
    if (isCallingNext) return;

    setState(() => isCallingNext = true);

    try {
      await queueService.callNext(
        doctorId: widget.doctor.id,
      );

      _message('Appel du prochain patient effectué');
    } catch (e) {
      _message('Erreur : $e');
    } finally {
      if (mounted) setState(() => isCallingNext = false);
    }
  }

  Future<void> _togglePriority(Ticket ticket) async {
    try {
      await queueService.setPriority(ticket.id, !ticket.priority);
      _message(ticket.priority ? 'Priorité retirée' : 'Urgence prioritaire');
    } catch (e) {
      _message('Erreur : $e');
    }
  }

  Future<void> _finishTicket(Ticket ticket) async {
    if (finishingIds.contains(ticket.id)) return;

    setState(() => finishingIds.add(ticket.id));

    try {
      await queueService.finishTicket(ticket.id);
      _message('Consultation terminée');
    } catch (e) {
      _message('Erreur : $e');
    } finally {
      if (mounted) setState(() => finishingIds.remove(ticket.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tickets = queueService.todayTickets.where((ticket) {
      return ticket.doctorId == widget.doctor.id;
    }).toList();

    final waiting = tickets
        .where((ticket) => ticket.status == 'En attente')
        .toList();

    final current = tickets
        .where((ticket) => ticket.status == 'En cours')
        .toList();

    final finished = tickets
        .where((ticket) =>
    ticket.status == 'Terminé' ||
        ticket.status == 'TerminÃ©' ||
        ticket.status == 'TerminÃƒÂ©')
        .toList();

    final sortedTickets = [...tickets]
      ..sort(Ticket.compareQueue);

    return Directionality(textDirection: TextDirection.ltr, child: Scaffold(
      appBar: AppBar(
        title: Text(widget.doctor.fullName),
      ),
      body: RefreshIndicator(
        onRefresh: _loadAppointments,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFDBEAFE),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.medical_services,
                    color: primaryColor,
                    size: 30,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.doctor.fullName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    widget.specialty.name,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            if (!ClinicHours.isOpen) ...[
              const _EmptyCard(
                message: ClinicHours.closedMessage,
                icon: Icons.lock_clock,
              ),
              const SizedBox(height: 14),
            ],

            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminCalendarPage(doctor: widget.doctor),
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.calendar_month),
              label: const Text('Calendrier des rendez-vous'),
            ),

            const SizedBox(height: 20),

            const Text(
              'Vue d’ensemble de la file',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _CounterCard(
                    title: 'En attente',
                    count: waiting.length,
                    color: Colors.orange,
                    icon: Icons.hourglass_empty,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CounterCard(
                    title: 'En cours',
                    count: current.length,
                    color: Colors.blue,
                    icon: Icons.person_search,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CounterCard(
                    title: 'Terminés',
                    count: finished.length,
                    color: Colors.green,
                    icon: Icons.check_circle_outline,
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
              ),
            ),

            const SizedBox(height: 10),

            if (current.isEmpty)
              const _EmptyCard(
                message: 'Aucun patient en consultation',
                icon: Icons.person_outline,
              )
            else
              _CurrentTicketCard(
                ticket: current.first,
                isLoading: finishingIds.contains(current.first.id),
                onFinish: () => _finishTicket(current.first),
              ),

            const SizedBox(height: 14),

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: ClinicHours.isOpen &&
                    current.isEmpty &&
                    waiting.isNotEmpty &&
                    !isCallingNext
                    ? _callNext
                    : null,
                icon: isCallingNext
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.campaign_outlined),
                label: Text(
                  isCallingNext
                      ? 'Appel en cours'
                      : 'Appeler le suivant',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Rendez-vous du jour',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (appointments.isEmpty)
              const _EmptyCard(
                message: 'Aucun rendez-vous prévu pour ce médecin',
                icon: Icons.calendar_today_outlined,
              )
            else
              ...appointments.map(_buildAppointmentCard),

            const SizedBox(height: 25),

            const Text(
              'Liste des tickets',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            if (sortedTickets.isEmpty)
              const _EmptyCard(
                message: 'Aucun ticket pour ce médecin',
                icon: Icons.confirmation_number_outlined,
              )
            else
              ...sortedTickets.map(
                    (ticket) => _TicketCard(
                  ticket: ticket,
                  onTogglePriority:
                  ticket.status == 'En attente' && ClinicHours.isOpen
                      ? () => _togglePriority(ticket)
                      : null,
                ),
              ),
          ],
        ),
      ),
    ));
  }

  Widget _buildAppointmentCard(
      QueryDocumentSnapshot<Map<String, dynamic>> appointment,
      ) {
    final data = appointment.data();

    final patientName = data['patientName'] as String? ?? 'Patient';
    final time = data['timeSlot'] as String? ?? '';
    final status = data['status'] as String? ?? 'confirmed';

    final isProcessing = processingIds.contains(appointment.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFDBEAFE),
                  child: Icon(Icons.person, color: primaryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    patientName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Text(
                  time,
                  style: const TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            _AppointmentStatus(status: status),

            if (status == 'confirmed') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isProcessing || !ClinicHours.isOpen
                          ? null
                          : () => _checkIn(appointment),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Confirmer présence'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Marquer absent',
                    onPressed: isProcessing || !ClinicHours.isOpen
                        ? null
                        : () => _markAbsent(appointment),
                    icon: const Icon(
                      Icons.person_off_outlined,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
              if (isProcessing) const LinearProgressIndicator(),
            ],

            if (status == 'checked_in')
              Text(
                'Ticket : ${data['ticketNumber'] ?? '-'}',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TicketHistoryPage extends StatefulWidget {
  const TicketHistoryPage({super.key});

  @override
  State<TicketHistoryPage> createState() => _TicketHistoryPageState();
}

class _TicketHistoryPageState extends State<TicketHistoryPage> {
  final QueueService queueService = QueueService.instance;
  final TextEditingController searchController = TextEditingController();

  bool showAll = false;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    queueService.addListener(_refresh);
  }

  @override
  void dispose() {
    queueService.removeListener(_refresh);
    searchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();

    final tickets = queueService.tickets.where((ticket) {
      if (!showAll && !_sameDay(ticket.createdAt, today)) {
        return false;
      }

      if (searchText.trim().isEmpty) return true;

      final query = searchText.toLowerCase();

      return ticket.number.toLowerCase().contains(query) ||
          (ticket.patientName ?? '').toLowerCase().contains(query) ||
          (ticket.doctorName ?? '').toLowerCase().contains(query) ||
          ticket.service.toLowerCase().contains(query);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Directionality(textDirection: TextDirection.ltr, child: Scaffold(
      appBar: AppBar(
        title: const Text('Tous les tickets'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() => searchText = value);
              },
              decoration: InputDecoration(
                hintText: 'Rechercher un ticket ou un patient',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchText.isNotEmpty
                    ? IconButton(
                  onPressed: () {
                    searchController.clear();
                    setState(() => searchText = '');
                  },
                  icon: const Icon(Icons.close),
                )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Aujourd’hui'),
                  icon: Icon(Icons.today),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Tous'),
                  icon: Icon(Icons.history),
                ),
              ],
              selected: {showAll},
              onSelectionChanged: (selection) {
                setState(() => showAll = selection.first);
              },
            ),
          ),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${tickets.length} ticket(s)',
                style: const TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: tickets.isEmpty
                ? const Center(
              child: Text('Aucun ticket trouvé'),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: tickets.length,
              itemBuilder: (context, index) {
                return _TicketCard(ticket: tickets[index]);
              },
            ),
          ),
        ],
      ),
    ));
  }
}

class _CounterCard extends StatelessWidget {
  final String title;
  final int count;
  final Color color;
  final IconData icon;

  const _CounterCard({
    required this.title,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 4,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentTicketCard extends StatelessWidget {
  final Ticket ticket;
  final bool isLoading;
  final VoidCallback onFinish;

  const _CurrentTicketCard({
    required this.ticket,
    required this.isLoading,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFDBEAFE),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 27,
              backgroundColor: primaryColor,
              child: Icon(
                Icons.person,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ticket actuel',
                    style: TextStyle(color: Colors.black54),
                  ),
                  Text(
                    ticket.number,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  Text(ticket.patientName ?? ticket.service),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Terminer la consultation',
              onPressed: isLoading ? null : onFinish,
              icon: isLoading
                  ? const CircularProgressIndicator()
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
}

class _TicketCard extends StatelessWidget {
  final Ticket ticket;
  final VoidCallback? onTogglePriority;

  const _TicketCard({required this.ticket, this.onTogglePriority});

  @override
  Widget build(BuildContext context) {
    final isWaiting = ticket.status == 'En attente';
    final isCurrent = ticket.status == 'En cours';

    final color = isWaiting
        ? Colors.orange
        : isCurrent
        ? Colors.blue
        : Colors.green;

    final status = ticket.status == 'TerminÃ©' ||
        ticket.status == 'TerminÃƒÂ©'
        ? 'Terminé'
        : ticket.status;

    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        onLongPress: onTogglePriority,
        tileColor: ticket.priority && isWaiting
            ? Colors.red.withValues(alpha: 0.08)
            : null,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.person, color: color),
        ),
        title: Text(
          ticket.number,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${ticket.patientName ?? 'Patient'}'
              '\n${ticket.doctorName ?? ticket.service}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isWaiting
                  ? Icons.hourglass_empty
                  : isCurrent
                  ? Icons.person_search
                  : Icons.check_circle,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              status,
              style: TextStyle(
                color: color,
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

class _AppointmentStatus extends StatelessWidget {
  final String status;

  const _AppointmentStatus({required this.status});

  @override
  Widget build(BuildContext context) {
    final label = status == 'checked_in'
        ? 'Présence confirmée'
        : status == 'absent'
        ? 'Absent'
        : 'En attente de présence';

    final color = status == 'checked_in'
        ? Colors.green
        : status == 'absent'
        ? Colors.red
        : Colors.orange;

    return Row(
      children: [
        Icon(Icons.circle, size: 9, color: color),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  final IconData icon;

  const _EmptyCard({
    required this.message,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, color: Colors.grey, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
