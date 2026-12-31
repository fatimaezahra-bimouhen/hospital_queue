
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/ticket.dart';
import '../models/specialty.dart';
import '../services/queue_service.dart';
import '../services/doctor_service.dart';
import '../services/notification_service.dart';
import '../services/voice_service.dart';
import 'doctors_page.dart';
import 'my_appointments_page.dart';

class PatientPage extends StatefulWidget {
  final VoidCallback onAdminTap;
  final VoidCallback onDisplayTap;

  const PatientPage({
    super.key,
    required this.onAdminTap,
    required this.onDisplayTap,
  });

  @override
  State<PatientPage> createState() => _PatientPageState();
}

class _PatientPageState extends State<PatientPage> {
  final QueueService queueService = QueueService.instance;

  late Future<List<Specialty>> specialtiesFuture;
  Ticket? myTicket;
  String language = 'ar';
  String? _alertedTicketId;

  bool get isArabic => language == 'ar';

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String tr(String ar, String fr) => isArabic ? ar : fr;

  @override
  void initState() {
    super.initState();

    myTicket = queueService.myTicket;
    queueService.addListener(_refresh);
    NotificationService.instance.prepare();
    specialtiesFuture = DoctorService.instance.getSpecialties();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _speakInstructions();
      _checkTurnApproaching();
    });
  }

  @override
  void dispose() {
    queueService.removeListener(_refresh);
    VoiceService.instance.stop();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;

    setState(() {
      myTicket = queueService.myTicket;
    });

    _checkTurnApproaching();
  }

  // Vrai quand il reste au plus 2 patients devant.
  bool get isTurnApproaching {
    final ticket = displayedTicket;
    if (ticket == null || ticket.status != 'En attente') return false;

    final isInQueue = _myWaitingQueue.any((item) => item.id == ticket.id);
    return isInQueue && peopleAhead <= 2;
  }

  String get _approachingMessage => tr(
    'اقترب دورك! المرجو الاستعداد.',
    'Votre tour approche ! Veuillez vous préparer.',
  );

  // Alerte une seule fois par ticket (tant que l'application est ouverte).
  Future<void> _checkTurnApproaching() async {
    final ticket = displayedTicket;
    if (ticket == null || !isTurnApproaching) return;
    if (_alertedTicketId == ticket.id) return;
    _alertedTicketId = ticket.id;

    HapticFeedback.vibrate();
    NotificationService.instance.showTurnApproaching(
      title: 'MyTicket - ${ticket.number}',
      body: _approachingMessage,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_approachingMessage),
        duration: const Duration(seconds: 6),
      ),
    );

    try {
      await VoiceService.instance.speak(
        _approachingMessage,
        language: language,
      );
    } catch (_) {
      if (mounted) _showVoiceError();
    }
  }

  Ticket? get displayedTicket {
    if (myTicket == null) return null;

    for (final ticket in queueService.tickets) {
      if (ticket.id == myTicket!.id) return ticket;
    }

    return myTicket;
  }

  List<Ticket> get _myWaitingQueue {
    final ticket = displayedTicket;
    if (ticket == null) return [];

    final waiting = queueService.todayTickets.where((item) {
      if (item.status != 'En attente') return false;

      if (ticket.doctorId != null && ticket.doctorId!.isNotEmpty) {
        return item.doctorId == ticket.doctorId;
      }

      return item.service == ticket.service;
    }).toList();

    waiting.sort(Ticket.compareQueue);
    return waiting;
  }

  int get peopleAhead {
    final ticket = displayedTicket;
    if (ticket == null || ticket.status != 'En attente') return 0;

    final index = _myWaitingQueue.indexWhere(
          (item) => item.id == ticket.id,
    );

    return index < 0 ? 0 : index;
  }

  String _specialtyName(Specialty specialty) {
    if (!isArabic) return specialty.name;

    switch (specialty.id) {
      case 'cardiologie':
        return 'أمراض القلب';
      case 'pediatrie':
        return 'طب الأطفال';
      case 'dermatologie':
        return 'الأمراض الجلدية';
      case 'consultation_generale':
        return 'الطب العام';
      default:
        return specialty.name;
    }
  }

  Color _specialtyColor(String id) {
    switch (id) {
      case 'cardiologie':
        return const Color(0xFFE11D48);
      case 'pediatrie':
        return const Color(0xFFD97706);
      case 'dermatologie':
        return const Color(0xFF9333EA);
      default:
        return const Color(0xFF2563EB);
    }
  }

  IconData _specialtyIcon(String id) {
    switch (id) {
      case 'cardiologie':
        return Icons.favorite_rounded;
      case 'pediatrie':
        return Icons.child_care_rounded;
      case 'dermatologie':
        return Icons.face_retouching_natural;
      case 'consultation_generale':
        return Icons.medical_services_rounded;
      default:
        return Icons.local_hospital_rounded;
    }
  }

  Future<void> _speakInstructions() async {
    try {
      final message = isArabic
          ? 'اختر التخصص الطبي الذي تريده.'
          : 'Choisissez la spécialité médicale que vous souhaitez.';

      await VoiceService.instance.speak(
        message,
        language: language,
      );
    } catch (_) {
      if (mounted) _showVoiceError();
    }
  }

  void _showVoiceError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(
            'تعذر تشغيل الصوت. تحقق من إعدادات الصوت في الهاتف.',
            'Impossible de lancer la lecture audio. Vérifiez les paramètres du téléphone.',
          ),
        ),
      ),
    );
  }

  void _openDoctors(Specialty specialty) {
    VoiceService.instance.stop();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorsPage(
          specialty: specialty,
          language: language,
        ),
      ),
    );
  }

  void _reloadSpecialties() {
    setState(() {
      specialtiesFuture = DoctorService.instance.getSpecialties();
    });
  }

  Widget _buildLanguageSelector() {
    return SegmentedButton<String>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: 'ar',
          label: Text('العربية'),
          icon: Icon(Icons.language),
        ),
        ButtonSegment(
          value: 'fr',
          label: Text('Français'),
          icon: Icon(Icons.language),
        ),
      ],
      selected: {language},
      onSelectionChanged: (selection) {
        setState(() {
          language = selection.first;
        });

        VoiceService.instance.stop();
      },
    );
  }

  Widget _buildOtherSpacesMenu() {
    return PopupMenuButton<String>(
      tooltip: tr('فضاءات أخرى', 'Autres espaces'),
      onSelected: (value) {
        VoiceService.instance.stop();

        if (value == 'admin') {
          widget.onAdminTap();
        } else if (value == 'display') {
          widget.onDisplayTap();
        }
      },
      offset: const Offset(0, 48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'admin',
          child: Row(
            children: [
              const Icon(
                Icons.admin_panel_settings_outlined,
                color: Color(0xFF1D4ED8),
              ),
              const SizedBox(width: 12),
              Text(tr('الإدارة', 'Administration')),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'display',
          child: Row(
            children: [
              const Icon(
                Icons.monitor_outlined,
                color: Color(0xFF1D4ED8),
              ),
              const SizedBox(width: 12),
              Text(tr('الشاشة العمومية', 'Affichage public')),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFF93BDF8),
            width: 1.5,
          ),
          color: Colors.white.withValues(alpha: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.grid_view_rounded,
              color: Color(0xFF1D4ED8),
              size: 21,
            ),
            const SizedBox(width: 7),
            Text(
              tr('فضاءات أخرى', 'Autres espaces'),
              style: const TextStyle(
                color: Color(0xFF1D4ED8),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Icon(
              Icons.arrow_drop_down,
              color: Color(0xFF1D4ED8),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: const Color(0xFFDBEAFE),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.local_hospital_rounded,
            color: Color(0xFF2563EB),
            size: 36,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MyTicket',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF102B69),
                ),
              ),
              Text(
                tr(
                  'صحتك، أولويتنا',
                  'Votre santé, notre priorité',
                ),
                maxLines: 2,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF475D91),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5),
        _buildOtherSpacesMenu(),
      ],
    );
  }

  Widget _buildWelcome() {
    return Column(
      children: [
        Text(
          tr('مرحبا بك', 'Bienvenue'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            color: Color(0xFF102B69),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          tr(
            'اختر التخصص الطبي الذي تريده.',
            'Choisissez votre spécialité',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 19,
            color: Color(0xFF475D91),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: 125,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFF3B82F6),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ],
    );
  }

  Widget _buildSpecialtyCard(Specialty specialty) {
    return Card(
      elevation: 2,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shadowColor: const Color(0xFF2563EB).withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(
          color: Color(0xFFDCE8FA),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDoctors(specialty),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 14,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: _specialtyColor(specialty.id).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _specialtyIcon(specialty.id),
                  size: 48,
                  color: _specialtyColor(specialty.id),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        _specialtyName(specialty),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF102B69),
                        ),
                      ),
                    ),
                    Icon(
                      isArabic
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: const Color(0xFF475D91),
                      size: 25,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpecialties(List<Specialty> specialties) {
    if (specialties.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            tr(
              'لا توجد تخصصات متاحة حالياً.',
              'Aucune spécialité disponible pour le moment.',
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: specialties.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 13,
        mainAxisSpacing: 13,
        mainAxisExtent: 176,
      ),
      itemBuilder: (context, index) {
        return _buildSpecialtyCard(specialties[index]);
      },
    );
  }



  Widget _buildTicketCard(Ticket ticket) {
    final isWaiting = ticket.status == 'En attente';
    final isCalled = ticket.status == 'En cours';

    final statusColor = isWaiting
        ? Colors.orange.shade800
        : isCalled
        ? Colors.blue.shade800
        : Colors.green.shade800;

    return Card(
      color: const Color(0xFFEAF2FF),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Icon(
              Icons.confirmation_number,
              size: 46,
              color: Color(0xFF2563EB),
            ),
            const SizedBox(height: 8),
            Text(
              tr('آخر تذكرة خاصة بك', 'Votre dernier ticket'),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ticket.number,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2563EB),
              ),
            ),
            const Divider(height: 26),
            Text(
              '${tr('التخصص', 'Spécialité')}: ${ticket.service}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            if (ticket.doctorName != null &&
                ticket.doctorName!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${tr('الطبيب', 'Docteur')}: ${ticket.doctorName}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              '${tr('الحالة', 'Statut')}: ${_ticketStatus(ticket.status)}',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
            if (isWaiting) ...[
              if (isTurnApproaching) ...[
                const SizedBox(height: 12),
                Text(
                  _approachingMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade900,
                  ),
                ),
              ],
              const Divider(height: 28),
              Text(
                tr(
                  'عدد الأشخاص الذين يسبقونك في طابور الطبيب',
                  'Nombre de patients devant vous',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                peopleAhead.toString(),
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2563EB),
                ),
              ),
              Text(
                tr(
                  'وقت الانتظار التقريبي: ${peopleAhead * 15} دقيقة',
                  'Attente estimée : ${peopleAhead * 15} min',
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                tr(
                  'هذا العدد يتغير حسب تقدم الطابور.',
                  'Ce nombre évolue selon l’avancement de la file d’attente.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ] else if (isCalled) ...[
              const SizedBox(height: 14),
              Text(
                tr(
                  'جاء دورك! توجه إلى مكان الفحص.',
                  'C’est votre tour ! Veuillez vous rendre à la salle d’examen.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ] else ...[
              const SizedBox(height: 14),
              Text(
                tr(
                    'انتهى الفحص الخاص بك.',
                    'Votre consultation est terminée.'
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _ticketStatus(String status) {
    switch (status) {
      case 'En attente':
        return tr('في الانتظار', 'En attente');
      case 'En cours':
        return tr('دورك الآن', 'En cours');
      case 'Terminé':
        return tr('انتهى الفحص', 'Terminé');
      default:
        return status;
    }
  }

  Widget _buildFooter() {
    return Column(
      children: [
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(
              child: Divider(
                color: Color(0xFF8DB9F4),
                thickness: 1.5,
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.monitor_heart_outlined,
              color: Color(0xFF2563EB),
              size: 42,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Divider(
                color: Color(0xFF8DB9F4),
                thickness: 1.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'MyTicket © 2026',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF102B69),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticket = displayedTicket;

    return Directionality(
      textDirection: textDirection,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F9FF),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _buildHeader()),
                  ],
                ),
                const SizedBox(height: 16),
                _buildLanguageSelector(),
                const SizedBox(height: 25),
                _buildWelcome(),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    VoiceService.instance.stop();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MyAppointmentsPage(
                          language: language,
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    minimumSize: const Size.fromHeight(50),
                  ),
                  icon: const Icon(Icons.event_note),
                  label: Text(tr('مواعيدي', 'Mes rendez-vous')),
                ),
                const SizedBox(height: 25),
                FutureBuilder<List<Specialty>>(
                  future: specialtiesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Text(
                                tr(
                                  'تعذر تحميل التخصصات.',
                                  'Impossible de charger les spécialités.',
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: _reloadSpecialties,
                                icon: const Icon(Icons.refresh),
                                label: Text(tr('إعادة المحاولة', 'Réessayer')),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return _buildSpecialties(snapshot.data ?? []);
                  },
                ),
                if (ticket != null) ...[
                  const SizedBox(height: 24),
                  _buildTicketCard(ticket),
                ],
                const SizedBox(height: 20),
                _buildFooter(),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.small(
          tooltip: tr('استمع إلى التعليمات', 'Écouter les instructions'),
          onPressed: _speakInstructions,
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          child: const Icon(Icons.volume_up_rounded),
        ),
      ),
    );
  }
}
