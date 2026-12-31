import 'package:flutter/material.dart';

import '../services/appointment_service.dart';
import '../services/notification_service.dart';
import '../services/queue_service.dart';

// Rendez-vous réservés depuis ce téléphone.
class MyAppointmentsPage extends StatefulWidget {
  final String language;

  const MyAppointmentsPage({super.key, required this.language});

  @override
  State<MyAppointmentsPage> createState() => _MyAppointmentsPageState();
}

class _MyAppointmentsPageState extends State<MyAppointmentsPage> {
  List<MapEntry<String, Map<String, dynamic>>> items = [];
  Map<String, String> codes = {};
  bool isLoading = true;
  bool hasError = false;

  bool get isArabic => widget.language == 'ar';

  String tr(String ar, String fr) => isArabic ? ar : fr;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // Date et heure exactes d'un rendez-vous.
  DateTime _dateTimeOf(Map<String, dynamic> data) {
    final date = data['date'].toDate() as DateTime;
    final parts = (data['timeSlot'] as String? ?? '00:00').split(':');

    return DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  Future<void> _load() async {
    try {
      final result = <MapEntry<String, Map<String, dynamic>>>[];

      for (final id in QueueService.instance.myAppointmentIds) {
        final data = await AppointmentService.instance.getAppointment(id);
        if (data == null) continue;

        // Les rendez-vous des jours passés sont retirés de la liste.
        final now = DateTime.now();
        if (_dateTimeOf(data).isBefore(DateTime(now.year, now.month, now.day))) {
          // Jamais confirmé : on l'annule aussi dans la base.
          if (data['status'] == 'confirmed') {
            try {
              await AppointmentService.instance.cancelAppointment(id);
            } catch (e) {
              debugPrint('Expired appointment: $e');
            }
          }

          await QueueService.instance.unfollowAppointment(id);
          continue;
        }

        result.add(MapEntry(id, data));
      }

      result.sort(
        (a, b) => _dateTimeOf(a.value).compareTo(_dateTimeOf(b.value)),
      );

      final savedCodes = <String, String>{};

      for (final entry in result) {
        final code = await AppointmentService.instance
            .getSavedBookingCode(entry.key);
        if (code != null) savedCodes[entry.key] = code;
      }

      if (!mounted) return;

      setState(() {
        codes = savedCodes;
        items = result;
        isLoading = false;
        hasError = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Future<void> _cancel(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('إلغاء الموعد', 'Annuler le rendez-vous')),
        content: Text(
          tr(
            'هل تريد فعلا إلغاء هذا الموعد؟',
            'Voulez-vous vraiment annuler ce rendez-vous ?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr('لا', 'Non')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr('نعم، ألغِ', 'Oui, annuler')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    String message;

    try {
      await AppointmentService.instance.cancelAppointment(id);
      await NotificationService.instance.cancelReminders(id);
      await QueueService.instance.unfollowAppointment(id);
      message = tr('تم إلغاء الموعد.', 'Rendez-vous annulé.');
    } catch (_) {
      message = tr(
        'تعذر إلغاء الموعد.',
        'Impossible d’annuler le rendez-vous.',
      );
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );

    await _load();
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'confirmed':
        return tr('محجوز', 'Réservé');
      case 'checked_in':
        return tr('تم تأكيد الحضور', 'Présence confirmée');
      case 'absent':
        return tr('غائب', 'Absent');
      default:
        return status;
    }
  }

  Widget _buildItem(MapEntry<String, Map<String, dynamic>> item) {
    final data = item.value;
    final dateTime = _dateTimeOf(data);
    final status = data['status'] as String? ?? '';
    final canCancel =
        status == 'confirmed' && dateTime.isAfter(DateTime.now());

    final day = '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.year}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$day  •  ${data['timeSlot']}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2563EB),
              ),
            ),
            const SizedBox(height: 8),
            Text('${data['specialtyName']} • ${data['doctorName']}'),
            Text('${data['patientName']}'),
            const SizedBox(height: 4),
            Text(
              _statusLabel(status),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (status == 'confirmed' && codes[item.key] != null) ...[
              const SizedBox(height: 10),
              Text(tr('رمز الحجز', 'Code de réservation')),
              SelectableText(
                codes[item.key]!,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ],
            if (canCancel)
              TextButton.icon(
                onPressed: () => _cancel(item.key),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                icon: const Icon(Icons.cancel_outlined),
                label: Text(tr('إلغاء الموعد', 'Annuler')),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(tr('مواعيدي', 'Mes rendez-vous'))),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (hasError)
                      Text(tr(
                        'تعذر تحميل المواعيد.',
                        'Impossible de charger les rendez-vous.',
                      ))
                    else if (items.isEmpty)
                      Text(tr('لا توجد مواعيد.', 'Aucun rendez-vous.'))
                    else
                      ...items.map(_buildItem),
                  ],
                ),
              ),
      ),
    );
  }
}
