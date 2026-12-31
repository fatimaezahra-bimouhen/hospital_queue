
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../models/doctor.dart';
import '../models/specialty.dart';
import '../services/appointment_service.dart';
import '../services/notification_service.dart';
import '../services/queue_service.dart';
import '../services/voice_service.dart';

class DoctorDetailsPage extends StatefulWidget {
  final Doctor doctor;
  final Specialty specialty;
  final String language;

  const DoctorDetailsPage({
    super.key,
    required this.doctor,
    required this.specialty,
    required this.language,
  });

  @override
  State<DoctorDetailsPage> createState() => _DoctorDetailsPageState();
}

class _DoctorDetailsPageState extends State<DoctorDetailsPage> {
  final TextEditingController patientNameController =
  TextEditingController();

  final stt.SpeechToText _speech = stt.SpeechToText();

  // Mettre à true pour fermer les rendez-vous le dimanche.
  static const bool closedOnSunday = false;

  late DateTime selectedDate = _firstAvailableDate();
  String? selectedTime;
  Set<String> bookedSlots = {};

  bool isBooking = false;
  bool allowNameAnnouncement = false;

  bool _speechInitialized = false;
  bool _isListening = false;
  String? _speechError;

  bool get isArabic => widget.language == 'ar';

  TextDirection get textDirection =>
      isArabic ? TextDirection.rtl : TextDirection.ltr;

  String tr(String ar, String fr) => isArabic ? ar : fr;

  static const List<String> morningSlots = [
    '09:00',
    '09:30',
    '10:00',
    '10:30',
    '11:00',
    '11:30',
  ];

  static const List<String> afternoonSlots = [
    '14:00',
    '14:30',
    '15:00',
    '15:30',
    '16:00',
    '16:30',
  ];

  bool _isOpenDay(DateTime date) =>
      !closedOnSunday || date.weekday != DateTime.sunday;

  bool _isPastSlot(DateTime date, String time) {
    final parts = time.split(':');
    final slot = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );

    return !slot.isAfter(DateTime.now());
  }

  // Premier jour ouvert qui a encore au moins un créneau à venir.
  DateTime _firstAvailableDate() {
    final now = DateTime.now();
    var date = DateTime(now.year, now.month, now.day);

    while (!_isOpenDay(date) || _isPastSlot(date, afternoonSlots.last)) {
      date = DateTime(date.year, date.month, date.day + 1);
    }

    return date;
  }

  // Créneaux déjà réservés pour ce médecin à la date choisie.
  Future<void> _loadBookedSlots() async {
    final date = selectedDate;

    try {
      final appointments =
      await AppointmentService.instance.getAppointmentsForDate(date);

      if (!mounted || date != selectedDate) return;

      setState(() {
        bookedSlots = appointments
            .where((item) => item.data()['doctorId'] == widget.doctor.id)
            .map((item) => item.data()['timeSlot'] as String? ?? '')
            .toSet();

        if (bookedSlots.contains(selectedTime)) selectedTime = null;
      });
    } catch (e) {
      // La transaction de réservation refuse quand même les doublons.
      debugPrint('Booked slots error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadBookedSlots();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      VoiceService.instance.speak(
        isArabic
            ? 'أدخل اسمك باستخدام الكتابة أو الميكروفون.'
            : 'Saisissez votre nom complet à l’aide du clavier ou du microphone.',
        language: widget.language,
      );
    });
  }

  @override
  void dispose() {
    unawaited(_speech.stop());
    patientNameController.dispose();
    super.dispose();
  }

  bool _isValidFullName(String name) {
    final namePattern = RegExp(
      r"^[A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\u064B-\u065F\u0670]+(?:[ '\u2019-][A-Za-zÀ-ÖØ-öø-ÿ\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\u064B-\u065F\u0670]+)+$",
    );

    return namePattern.hasMatch(name);
  }

  Future<void> _speakDoctorInfo() async {
    final doctor = widget.doctor;

    final message = isArabic
        ? 'الطبيب ${doctor.fullName}. '
        'التخصص ${widget.specialty.name}. '
        '${doctor.description.isNotEmpty ? doctor.description : ''}'
        : 'Docteur ${doctor.fullName}. '
        'Spécialité : ${widget.specialty.name}. '
        '${doctor.description.isNotEmpty ? doctor.description : ''}';

    try {
      await VoiceService.instance.speak(
        message,
        language: widget.language,
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        tr(
          'تعذر تشغيل الصوت.',
          'Impossible de lancer la lecture audio.',
        ),
      );
    }
  }

  Future<String?> _getRecognitionLocale() async {
    try {
      final locales = await _speech.locales();
      final languagePrefix = isArabic ? 'ar' : 'fr';

      final matchingLocales = locales
          .where(
            (locale) =>
            locale.localeId.toLowerCase().startsWith(languagePrefix),
      )
          .toList();

      final preferredLocales = isArabic
          ? ['ar_MA', 'ar-MA', 'ar_SA', 'ar-SA', 'ar_EG', 'ar-EG']
          : ['fr_FR', 'fr-FR', 'fr_CA', 'fr-CA'];

      for (final preferred in preferredLocales) {
        for (final locale in matchingLocales) {
          if (locale.localeId.toLowerCase() == preferred.toLowerCase()) {
            return locale.localeId;
          }
        }
      }

      return matchingLocales.isNotEmpty
          ? matchingLocales.first.localeId
          : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _startListening() async {
    if (_isListening) return;

    try {
      if (!_speechInitialized) {
        final available = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;

            if (status == 'notListening' || status == 'done') {
              setState(() {
                _isListening = false;
              });
            }
          },
          onError: (error) {
            if (!mounted) return;

            setState(() {
              _isListening = false;
              _speechError = error.errorMsg;
            });
          },
        );

        _speechInitialized = available;
      }

      if (!_speechInitialized) {
        if (!mounted) return;

        _showMessage(
          tr(
            'تعذر تشغيل الميكروفون. تأكد من السماح باستعماله في الهاتف.',
            'Impossible d’utiliser le microphone. Vérifiez les autorisations du téléphone.',
          ),
        );
        return;
      }

      setState(() {
        _speechError = null;
      });

      await VoiceService.instance.speak(
        isArabic
            ? 'يرجى نطق اسمك الكامل بوضوح.'
            : 'Prononcez clairement votre nom complet.',
        language: widget.language,
      );

      if (!mounted) return;

      final localeId = await _getRecognitionLocale();

      if (localeId == null) {
        if (!mounted) return;

        setState(() {
          _isListening = false;
          _speechError = 'recognition_locale_unavailable';
        });

        _showMessage(
          tr(
            'التعرف على الكلام بالعربية غير متاح في هذا الهاتف. استعمل لوحة المفاتيح.',
            'La reconnaissance vocale en français est indisponible sur ce téléphone. Utilisez le clavier.',
          ),
        );
        return;
      }

      setState(() {
        _isListening = true;
      });

      await _speech.listen(
        onResult: (result) {
          if (!mounted || !result.finalResult) return;

          final recognizedText = result.recognizedWords.trim();

          if (recognizedText.isNotEmpty) {
            setState(() {
              patientNameController.value = TextEditingValue(
                text: recognizedText,
                selection: TextSelection.collapsed(
                  offset: recognizedText.length,
                ),
              );
            });
          }

          unawaited(_handleFinalSpeechResult());
        },
        listenOptions: stt.SpeechListenOptions(
          localeId: localeId,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
          partialResults: false,
          listenMode: stt.ListenMode.dictation,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isListening = false;
      });

      _showMessage(
        tr(
          'وقع مشكل أثناء استعمال الميكروفون. حاول مرة أخرى.',
          'Une erreur est survenue pendant l’utilisation du microphone.',
        ),
      );
    }
  }

  Future<void> _handleFinalSpeechResult() async {
    if (!mounted) return;

    await _speech.stop();

    if (!mounted) return;

    setState(() {
      _isListening = false;
    });

    if (patientNameController.text.trim().isNotEmpty) {
      await VoiceService.instance.speak(
        isArabic
            ? 'يرجى التأكد من صحة الاسم قبل المتابعة.'
            : 'Vérifiez que votre nom est correctement écrit avant de continuer.',
        language: widget.language,
      );
    }
  }

  Future<void> _stopListening() async {
    await _speech.stop();

    if (!mounted) return;

    setState(() {
      _isListening = false;
    });
  }

  Future<void> _selectDate() async {
    final today = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate.isBefore(_firstAvailableDate())
          ? _firstAvailableDate()
          : selectedDate,
      selectableDayPredicate: (day) =>
      _isOpenDay(day) && !_isPastSlot(day, afternoonSlots.last),
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year, today.month, today.day + 28),
      locale: isArabic ? const Locale('ar') : const Locale('fr'),
      cancelText: tr('إلغاء', 'Annuler'),
      confirmText: tr('تأكيد', 'Confirmer'),
      helpText: tr('اختر تاريخ الموعد', 'Choisir la date du rendez-vous'),
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
        selectedTime = null;
        bookedSlots = {};
      });
      await _loadBookedSlots();
    }
  }

  static const int maxUpcoming = 3;

  // Rendez-vous encore à venir réservés depuis ce téléphone.
  Future<int> _upcomingCount() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var count = 0;

    for (final id in QueueService.instance.myAppointmentIds) {
      final data = await AppointmentService.instance.getAppointment(id);

      if (data != null &&
          data['status'] == 'confirmed' &&
          !(data['date'].toDate() as DateTime).isBefore(today)) {
        count++;
      }
    }

    return count;
  }

  Future<void> _bookAppointment() async {
    final patientName = patientNameController.text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (patientName.isEmpty) {
      _showMessage(
        tr(
          'المرجو إدخال الاسم الكامل للمريض.',
          'Veuillez saisir le nom complet du patient.',
        ),
      );
      return;
    }

    if (!_isValidFullName(patientName)) {
      _showMessage(
        tr(
          'المرجو إدخال الاسم الكامل بشكل صحيح (اسمين على الأقل).',
          'Veuillez saisir un nom complet valide (au moins deux noms).',
        ),
      );
      return;
    }

    if (selectedTime == null) {
      _showMessage(
        tr(
          'المرجو اختيار ساعة الموعد.',
          'Veuillez choisir une heure de rendez-vous.',
        ),
      );
      return;
    }

    if (_isPastSlot(selectedDate, selectedTime!)) {
      setState(() => selectedTime = null);
      _showMessage(
        tr(
          'هذه الساعة قد مرت. المرجو اختيار ساعة أخرى.',
          'Cette heure est déjà passée. Veuillez en choisir une autre.',
        ),
      );
      return;
    }

    setState(() {
      isBooking = true;
    });

    try {
      if (await _upcomingCount() >= maxUpcoming) {
        if (!mounted) return;

        setState(() => isBooking = false);
        _showMessage(
          tr(
            'لا يمكن حجز أكثر من $maxUpcoming مواعيد قادمة من نفس الهاتف.',
            'Maximum $maxUpcoming rendez-vous à venir par téléphone.',
          ),
        );
        return;
      }

      final booked =
      await AppointmentService.instance.bookAppointmentWithCode(
        patientName: patientName,
        doctorId: widget.doctor.id,
        doctorName: widget.doctor.fullName,
        specialtyId: widget.specialty.id,
        specialtyName: widget.specialty.name,
        date: selectedDate,
        timeSlot: selectedTime!,
        allowNameAnnouncement: allowNameAnnouncement,
      );

      if (!mounted) return;

      setState(() {
        isBooking = false;
      });

      await _loadBookedSlots();
      if (!mounted) return;

      if (booked.success) {
        // Le rendez-vous est enregistré : une erreur dans le suivi ou les
        // rappels ne doit pas cacher le code de réservation.
        try {
          await QueueService.instance.followAppointment(booked.appointmentId!);
        } catch (e, s) {
          debugPrint('Follow error: $e\n$s');
        }

        try {
          final parts = selectedTime!.split(':');

          await NotificationService.instance.scheduleReminders(
            appointmentId: booked.appointmentId!,
            appointment: DateTime(
              selectedDate.year,
              selectedDate.month,
              selectedDate.day,
              int.parse(parts[0]),
              int.parse(parts[1]),
            ),
            title: tr('تذكير بموعدك', 'Rappel de rendez-vous'),
            body: '${widget.doctor.fullName} - $_formattedDate $selectedTime',
          );
        } catch (e, s) {
          debugPrint('Reminder error: $e\n$s');
        }

        if (!mounted) return;

        _showBookingConfirmation(patientName, booked.bookingCode!);
      } else {
        _showMessage(
          tr(
            'هذه الساعة محجوزة بالفعل. المرجو اختيار ساعة أخرى.',
            'Ce créneau est déjà réservé. Veuillez choisir une autre heure.',
          ),
        );
      }
    } catch (e, s) {
      debugPrint('Booking error: $e\n$s');
      if (!mounted) return;

      setState(() {
        isBooking = false;
      });

      _showMessage(
        tr(
          'وقع خطأ أثناء الحجز. المرجو المحاولة مرة أخرى.',
          'Une erreur est survenue. Veuillez réessayer.',
        ),
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String get _formattedDate {
    return '${selectedDate.day.toString().padLeft(2, '0')}/'
        '${selectedDate.month.toString().padLeft(2, '0')}/'
        '${selectedDate.year}';
  }

  void _showBookingConfirmation(String patientName, String bookingCode) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: textDirection,
        child: AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 48,
          ),
          title: Text(
            tr('تم تأكيد الموعد', 'Rendez-vous confirmé'),
            textAlign: TextAlign.center,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isArabic
                      ? 'مرحبا $patientName، تم حجز موعدك بنجاح مع الطبيب ${widget.doctor.fullName}.'
                      : 'Bonjour $patientName, votre rendez-vous avec le docteur ${widget.doctor.fullName} a été réservé avec succès.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  tr('رمز الحجز الخاص بك', 'Votre code de réservation'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SelectableText(
                    bookingCode,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: bookingCode),
                      );

                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            tr(
                              'تم نسخ رمز الحجز بنجاح.',
                              'Code de réservation copié.',
                            ),
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    label: Text(
                      tr('نسخ رمز الحجز', 'Copier le code'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    'مهم: احتفظ بهذا الرمز أو اكتبه في مكان آمن. قدمه عند الاستقبال إذا طُلب منك.',
                    'Important : conservez ce code en lieu sûr. Présentez-le à l’accueil si on vous le demande.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13),
                ),
                const Divider(height: 24),
                Text(
                  '${tr('التاريخ', 'Date')}: $_formattedDate\n'
                      '${tr('الساعة', 'Heure')}: $selectedTime',
                  textAlign: TextAlign.center,
                  textDirection: textDirection,
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    'ملاحظة: رمز الحجز ليس رقم التذكرة. تُنشأ التذكرة عند وصولك وتأكيد حضورك لدى الاستقبال.',
                    'Remarque : ce code n’est pas un numéro de ticket. Votre ticket sera créé après confirmation de votre présence à l’accueil.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.deepOrange,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  Navigator.pop(context);
                },
                child: Text(tr('حسناً', 'OK')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSlots(List<String> slots) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: slots.map((time) {
        final isSelected = selectedTime == time;

        return ChoiceChip(
          avatar: Icon(
            isSelected ? Icons.check_circle : Icons.access_time,
            size: 18,
          ),
          label: Text(
            time,
            textDirection: TextDirection.ltr,
          ),
          selected: isSelected,
          // Créneau passé ou déjà réservé : grisé.
          onSelected: _isPastSlot(selectedDate, time) ||
              bookedSlots.contains(time)
              ? null
              : (_) {
            setState(() {
              selectedTime = time;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.doctor;
    final fee = doctor.consultationFee;

    return Directionality(
      textDirection: textDirection,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('معلومات الطبيب', 'Informations du médecin')),
          centerTitle: true,
          actions: [
            IconButton(
              onPressed: _speakDoctorInfo,
              tooltip: tr(
                'استمع إلى معلومات الطبيب',
                'Écouter les informations',
              ),
              icon: const Icon(Icons.volume_up),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor:
                  Theme.of(context).colorScheme.primaryContainer,
                  child: Icon(
                    Icons.medical_services,
                    size: 48,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  doctor.fullName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  widget.specialty.name,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle(
                        tr('نبذة عن الطبيب', 'À propos du médecin'),
                        Icons.info_outline,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        doctor.description.isEmpty
                            ? tr(
                          'لا توجد معلومات إضافية متاحة حالياً.',
                          'Aucune information supplémentaire disponible.',
                        )
                            : doctor.description,
                        style: const TextStyle(fontSize: 15),
                      ),
                      const Divider(height: 28),
                      _buildSectionTitle(
                        tr('ثمن الاستشارة', 'Prix de la consultation'),
                        Icons.payments_outlined,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        fee == null
                            ? tr(
                          'الثمن غير محدد حالياً',
                          'Prix non défini pour le moment',
                        )
                            : isArabic
                            ? '${fee.toStringAsFixed(fee == fee.roundToDouble() ? 0 : 2)} درهم'
                            : '${fee.toStringAsFixed(fee == fee.roundToDouble() ? 0 : 2)} DH',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(
                tr('حجز موعد', 'Prendre un rendez-vous'),
                Icons.calendar_month,
              ),
              const SizedBox(height: 16),
              Text(
                tr('الاسم الكامل للمريض', 'Nom complet du patient'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: patientNameController,
                textInputAction: TextInputAction.next,
                textDirection: textDirection,
                decoration: InputDecoration(
                  hintText: tr(
                    'أدخل الاسم الكامل',
                    'Saisissez votre nom complet',
                  ),
                  prefixIcon: const Icon(Icons.person_outline),
                  suffixIcon: IconButton(
                    onPressed: _isListening
                        ? _stopListening
                        : _startListening,
                    tooltip: _isListening
                        ? tr('إيقاف الميكروفون', 'Arrêter le microphone')
                        : tr('استعمال الميكروفون', 'Utiliser le microphone'),
                    icon: Icon(
                      _isListening ? Icons.stop_circle : Icons.mic,
                      color: _isListening ? Colors.red : null,
                    ),
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 6),
              if (_isListening)
                Row(
                  children: [
                    const Icon(
                      Icons.mic,
                      color: Colors.red,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tr(
                        'جارٍ الاستماع... يرجى التحدث بوضوح.',
                        'Écoute en cours... Parlez clairement.',
                      ),
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  tr(
                    'يمكنك كتابة الاسم أو استخدام الميكروفون. يرجى مراجعة الاسم وتصحيحه قبل المتابعة.',
                    'Vous pouvez écrire votre nom ou utiliser le microphone. Vérifiez et corrigez le texte avant de continuer.',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              if (_speechError != null) ...[
                const SizedBox(height: 4),
                Text(
                  tr(
                    'تعذر التعرف على الكلام. حاول مرة أخرى أو اكتب الاسم.',
                    'La reconnaissance vocale a échoué. Réessayez ou saisissez votre nom.',
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              CheckboxListTile(
                value: allowNameAnnouncement,
                onChanged: (value) {
                  setState(() {
                    allowNameAnnouncement = value ?? false;
                  });
                },
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  tr(
                    'أوافق على عرض اسمي الأول والإعلان عنه صوتياً عند النداء.',
                    'J’accepte l’affichage et l’annonce vocale de mon prénom lors de l’appel.',
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
                subtitle: Text(
                  tr(
                    'إذا لم توافق، سيُستعمل رقم التذكرة فقط.',
                    'Sans votre accord, seul le numéro du ticket sera utilisé.',
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                tr('1. اختر تاريخ الموعد', '1. Choisir la date'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _selectDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    _formattedDate,
                    textDirection: TextDirection.ltr,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                tr('2. اختر ساعة الموعد', '2. Choisir l’heure'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Text(
                tr('الفترة الصباحية', 'Matin'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              _buildTimeSlots(morningSlots),
              const SizedBox(height: 18),
              Text(
                tr('فترة ما بعد الظهر', 'Après-midi'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              _buildTimeSlots(afternoonSlots),
              const SizedBox(height: 26),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: isBooking ? null : _bookAppointment,
                  icon: isBooking
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    isBooking
                        ? tr('جارٍ الحجز...', 'Réservation en cours...')
                        : tr('تأكيد الموعد', 'Confirmer le rendez-vous'),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
