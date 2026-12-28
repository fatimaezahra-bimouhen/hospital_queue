
import 'package:flutter/material.dart';

import '../models/doctor.dart';
import '../models/specialty.dart';
import '../services/doctor_service.dart';
import '../services/voice_service.dart';
import 'doctor_details_page.dart';

class DoctorsPage extends StatefulWidget {
  final Specialty specialty;
  final String language;

  const DoctorsPage({
    super.key,
    required this.specialty,
    required this.language,
  });

  @override
  State<DoctorsPage> createState() => _DoctorsPageState();
}

class _DoctorsPageState extends State<DoctorsPage> {
  final TextEditingController searchController = TextEditingController();

  late Future<List<Doctor>> doctorsFuture;
  String searchQuery = '';

  bool get isArabic => widget.language == 'ar';
  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String tr(String ar, String fr) => isArabic ? ar : fr;

  static const List<Color> cardColors = [
    Color(0xFFE3F2FD),
    Color(0xFFE8F5E9),
    Color(0xFFFFF3E0),
    Color(0xFFF3E5F5),
  ];

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  void _loadDoctors() {
    doctorsFuture =
        DoctorService.instance.getDoctorsBySpecialty(widget.specialty.id);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String get specialtyName {
    if (!isArabic) return widget.specialty.name;

    switch (widget.specialty.id) {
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
        return widget.specialty.name;
    }
  }

  List<Doctor> _filterDoctors(List<Doctor> doctors) {
    final query = searchQuery.trim().toLowerCase();

    if (query.isEmpty) return doctors;

    return doctors.where((doctor) {
      return doctor.fullName.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _speakDoctor(Doctor doctor) async {
    final message = isArabic
        ? 'الطبيب ${doctor.fullName}، تخصص $specialtyName. '
        'اضغط على البطاقة لمعرفة المعلومات وحجز موعد.'
        : 'Docteur ${doctor.fullName}, spécialité $specialtyName. '
        'Appuyez sur la carte pour consulter les informations et prendre rendez-vous.';

    try {
      await VoiceService.instance.speak(
        message,
        language: widget.language,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'تعذر تشغيل الصوت.',
              'Impossible de lancer la lecture audio.',
            ),
          ),
        ),
      );
    }
  }

  void _openDoctorDetails(Doctor doctor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoctorDetailsPage(
          doctor: doctor,
          specialty: widget.specialty,
          language: widget.language,
        ),
      ),
    );
  }

  Widget _buildDoctorCard(Doctor doctor, int index) {
    final color = cardColors[index % cardColors.length];

    return Card(
      elevation: 2,
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        onTap: () => _openDoctorDetails(doctor),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                child: Icon(
                  Icons.medical_services_outlined,
                  size: 36,
                  color: Color(0xFF2563EB),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                doctor.fullName,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                specialtyName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.touch_app,
                    size: 16,
                    color: Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      tr('عرض المعلومات', 'Voir les détails'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: tr(
                      'استمع إلى اسم الطبيب',
                      'Écouter le nom du médecin',
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _speakDoctor(doctor),
                    icon: const Icon(
                      Icons.volume_up_outlined,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoctorsList(List<Doctor> doctors) {
    final filteredDoctors = _filterDoctors(doctors);

    if (filteredDoctors.isEmpty) {
      return Center(
        child: Text(
          doctors.isEmpty
              ? tr(
            'لا يوجد أطباء متاحون في هذا التخصص حالياً.',
            'Aucun médecin disponible dans cette spécialité.',
          )
              : tr(
            'لم يتم العثور على طبيب بهذا الاسم.',
            'Aucun médecin trouvé avec ce nom.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.82,
      ),
      itemCount: filteredDoctors.length,
      itemBuilder: (context, index) {
        return _buildDoctorCard(filteredDoctors[index], index);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: textDirection,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isArabic ? 'أطباء $specialtyName' : 'Médecins : $specialtyName',
          ),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: searchController,
                textDirection: textDirection,
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: tr(
                    'ابحث عن الطبيب باسمه',
                    'Rechercher un médecin par son nom',
                  ),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                    onPressed: () {
                      searchController.clear();
                      setState(() {
                        searchQuery = '';
                      });
                    },
                    icon: const Icon(Icons.clear),
                  )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: FutureBuilder<List<Doctor>>(
                  future: doctorsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 45,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              tr(
                                'تعذر تحميل الأطباء. تحقق من الاتصال بالإنترنت.',
                                'Impossible de charger les médecins. Vérifiez votre connexion Internet.',
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () {
                                setState(_loadDoctors);
                              },
                              icon: const Icon(Icons.refresh),
                              label: Text(
                                tr('إعادة المحاولة', 'Réessayer'),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return _buildDoctorsList(snapshot.data ?? []);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
