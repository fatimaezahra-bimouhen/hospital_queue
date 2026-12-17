
import 'package:flutter/material.dart';

import '../models/ticket.dart';
import '../models/specialty.dart';
import '../services/queue_service.dart';
import '../services/doctor_service.dart';
import '../services/voice_service.dart';
import 'doctors_page.dart';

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

  bool get isArabic => language == 'ar';

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String tr(String ar, String fr) => isArabic ? ar : fr;

  @override
  void initState() {
    super.initState();

    myTicket = queueService.myTicket;
    queueService.addListener(_refresh);
    specialtiesFuture = DoctorService.instance.getSpecialties();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _speakInstructions();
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

    final waiting = queueService.tickets.where((item) {
      if (item.status != 'En attente') return false;

      if (ticket.doctorId != null && ticket.doctorId!.isNotEmpty) {
        return item.doctorId == ticket.doctorId;
      }

      return item.service == ticket.service;
    }).toList();

    waiting.sort((a, b) => a.createdAt.compareTo(b.createdAt));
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
      case 'ophtalmologie':
        return 'طب العيون';
      case 'orl':
        return 'الأنف والأذن والحنجرة';
      case 'gynecologie':
        return 'طب النساء';
      case 'dentisterie':
        return 'طب الأسنان';
      case 'neurologie':
        return 'طب الأعصاب';
      case 'orthopedie':
        return 'طب العظام';
      case 'pneumologie':
        return 'أمراض الجهاز التنفسي';
      case 'gastro_enterologie':
        return 'أمراض الجهاز الهضمي';
      case 'urologie':
        return 'طب المسالك البولية';
      default:
        return specialty.name;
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
      case 'ophtalmologie':
        return Icons.visibility_rounded;
      case 'orl':
        return Icons.hearing_rounded;
      case 'gynecologie':
        return Icons.pregnant_woman_rounded;
      case 'dentisterie':
        return Icons.medication_rounded;
      case 'neurologie':
        return Icons.psychology_rounded;
      case 'orthopedie':
        return Icons.accessibility_new_rounded;
      case 'pneumologie':
        return Icons.air_rounded;
      case 'gastro_enterologie':
        return Icons.restaurant_rounded;
      case 'urologie':
        return Icons.health_and_safety_rounded;
      default:
        return Icons.local_hospital_rounded;
    }
  }

  Future<void> _speakInstructions() async {
    try {
      final message = isArabic
          ? 'اختار التخصص الطبي اللي بغيتي.'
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
            'اختار التخصص الطبي اللي بغيتي',
            'Choisissez votre spécialité',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 19,
            color: Color(0xFF526A9D),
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
                decoration: const BoxDecoration(
                  color: Color(0xFFEAF2FF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _specialtyIcon(specialty.id),
                  size: 48,
                  color: const Color(0xFF1765D8),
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
                      color: const Color(0xFF526A9D),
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

  Widget _buildBookingBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDCE8FA)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_month_rounded,
            color: Color(0xFF1765D8),
            size: 42,
          ),
          const SizedBox(width: 13),
          Container(
            width: 2,
            height: 48,
            color: const Color(0xFF2563EB),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    'احجز موعدك بسهولة',
                    'Prenez rendez-vous facilement',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF102B69),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    'سريع • بسيط • آمن',
                    'Rapide • Simple • Sécurisé',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF526A9D),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_rounded,
            color: Colors.white,
            size: 22,
          ),
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFF1765D8),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
        ],
      ),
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
      color: const Color(0xFFEFF6FF),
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
              tr('آخر تذكرة خاصة بك', 'Your latest ticket'),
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
              '${tr('التخصص', 'Specialty')}: ${ticket.service}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            if (ticket.doctorName != null &&
                ticket.doctorName!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${tr('الطبيب', 'Doctor')}: ${ticket.doctorName}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              '${tr('الحالة', 'Status')}: ${_ticketStatus(ticket.status)}',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
            if (isWaiting) ...[
              const Divider(height: 28),
              Text(
                tr(
                  'عدد الأشخاص الذين يسبقونك في طابور الطبيب',
                  'Number of patients ahead of you',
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
                  'هذا العدد يتغير حسب تقدم الطابور.',
                  'This number changes as the queue progresses.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ] else if (isCalled) ...[
              const SizedBox(height: 14),
              Text(
                tr(
                  'جاء دورك! توجه إلى مكان الفحص.',
                  'It is your turn! Please go to the examination room.',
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
                  'Your examination is finished.',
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
        return tr('في الانتظار', 'Waiting');
      case 'En cours':
        return tr('دورك الآن', 'Your turn');
      case 'Terminé':
      case 'TerminÃ©':
        return tr('انتهى الفحص', 'Finished');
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
        backgroundColor: const Color(0xFFF3F7FF),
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
                                  'Unable to load specialties.',
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: _reloadSpecialties,
                                icon: const Icon(Icons.refresh),
                                label: Text(tr('إعادة المحاولة', 'Retry')),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return _buildSpecialties(snapshot.data ?? []);
                  },
                ),
                const SizedBox(height: 24),
                _buildBookingBanner(),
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
