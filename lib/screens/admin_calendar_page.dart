import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/specialty.dart';
import '../services/appointment_service.dart';

typedef _Appointments = List<QueryDocumentSnapshot<Map<String, dynamic>>>;

const List<String> _months = [
  'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', 'Juillet',
  'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
];

const List<String> _days = [
  'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche',
];

// Calendrier des rendez-vous d'une spécialité : mois, semaines, jours.
class AdminCalendarPage extends StatefulWidget {
  final Specialty specialty;

  const AdminCalendarPage({super.key, required this.specialty});

  @override
  State<AdminCalendarPage> createState() => _AdminCalendarPageState();
}

class _AdminCalendarPageState extends State<AdminCalendarPage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  _Appointments appointments = [];
  bool isLoading = true;
  bool hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final requested = month;

    try {
      final all = await AppointmentService.instance.getAppointmentsBetween(
        requested,
        DateTime(requested.year, requested.month + 1),
      );

      if (!mounted || requested != month) return;

      setState(() {
        appointments = all
            .where((a) => a.data()['specialtyId'] == widget.specialty.id)
            .toList();
        isLoading = false;
        hasError = false;
      });
    } catch (_) {
      if (!mounted || requested != month) return;

      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  void _changeMonth(int step) {
    setState(() {
      month = DateTime(month.year, month.month + step);
      appointments = [];
      isLoading = true;
    });
    _load();
  }

  // Semaines du mois, du lundi au dimanche.
  List<List<DateTime>> get _weeks {
    final weeks = <List<DateTime>>[];
    final count = DateTime(month.year, month.month + 1, 0).day;

    for (var day = 1; day <= count; day++) {
      final date = DateTime(month.year, month.month, day);

      if (weeks.isEmpty || date.weekday == DateTime.monday) weeks.add([]);
      weeks.last.add(date);
    }

    return weeks;
  }

  _Appointments _of(DateTime day) {
    return appointments.where((a) {
      final date = (a.data()['date'] as Timestamp).toDate();
      return date.year == day.year &&
          date.month == day.month &&
          date.day == day.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final weeks = _weeks;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text('Calendrier - ${widget.specialty.name}')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '${_months[month.month - 1]} ${month.year}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (hasError)
              const Text('Impossible de charger les rendez-vous.')
            else
              for (var i = 0; i < weeks.length; i++)
                Card(
                  child: ExpansionTile(
                    key: ValueKey('${month.month}-$i'),
                    title: Text('Semaine ${i + 1}'),
                    subtitle: Text(
                      'Du ${weeks[i].first.day} au ${weeks[i].last.day}  •  '
                          '${weeks[i].fold<int>(0, (n, d) => n + _of(d).length)}'
                          ' rendez-vous',
                    ),
                    children: [
                      for (final day in weeks[i])
                        ListTile(
                          title: Text('${_days[day.weekday - 1]} ${day.day}'),
                          trailing: Text('${_of(day).length} RDV'),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _DayPage(
                                day: day,
                                appointments: _of(day),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

// Rendez-vous d'un jour, classés par heure.
class _DayPage extends StatelessWidget {
  final DateTime day;
  final _Appointments appointments;

  const _DayPage({required this.day, required this.appointments});

  String _status(Map<String, dynamic> data) {
    switch (data['status']) {
      case 'checked_in':
        return 'Ticket ${data['ticketNumber'] ?? ''}';
      case 'absent':
        return 'Absent';
      default:
        return 'Réservé';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            '${_days[day.weekday - 1]} ${day.day} '
                '${_months[day.month - 1]}',
          ),
        ),
        body: appointments.isEmpty
            ? const Center(child: Text('Aucun rendez-vous ce jour'))
            : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final item in appointments)
              Card(
                child: ListTile(
                  leading: Text(
                    '${item.data()['timeSlot']}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  title: Text('${item.data()['patientName']}'),
                  subtitle: Text('${item.data()['doctorName']}'),
                  trailing: Text(_status(item.data())),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
