import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/doctor.dart';
import '../services/appointment_service.dart';

typedef _Appointments = List<QueryDocumentSnapshot<Map<String, dynamic>>>;

const List<String> _months = [
  'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin', 'Juillet',
  'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
];

const List<String> _days = [
  'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche',
];

// Calendrier des rendez-vous d'un médecin : mois, semaines, jours.
class AdminCalendarPage extends StatefulWidget {
  final Doctor doctor;

  const AdminCalendarPage({super.key, required this.doctor});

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
            .where((a) => a.data()['doctorId'] == widget.doctor.id)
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

  bool _isToday(DateTime day) {
    final now = DateTime.now();
    return day.year == now.year &&
        day.month == now.month &&
        day.day == now.day;
  }

  Widget _arrow(IconData icon, int step) {
    return IconButton.filled(
      onPressed: () => _changeMonth(step),
      style: IconButton.styleFrom(backgroundColor: Colors.white24),
      icon: Icon(icon, color: Colors.white),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF102B69), Color(0xFF2563EB), Color(0xFF60A5FA)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white,
                child: Icon(Icons.medical_services, color: Color(0xFF2563EB)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.doctor.fullName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _arrow(Icons.chevron_left, -1),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${_months[month.month - 1]} ${month.year}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      isLoading || hasError
                          ? '...'
                          : '${appointments.length} rendez-vous ce mois',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              _arrow(Icons.chevron_right, 1),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDay(DateTime day) {
    final count = _of(day).length;
    final today = _isToday(day);
    final busy = count > 0;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _DayPage(day: day, appointments: _of(day)),
        ),
      ),
      child: Container(
        width: 72,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: busy ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: today ? const Color(0xFFF59E0B) : Colors.transparent,
            width: 2.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              _days[day.weekday - 1].substring(0, 3),
              style: TextStyle(
                fontSize: 12,
                color: busy ? Colors.white70 : Colors.black54,
              ),
            ),
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: busy ? Colors.white : const Color(0xFF102B69),
              ),
            ),
            Text(
              '$count RDV',
              style: TextStyle(
                fontSize: 11,
                color: busy ? Colors.white : Colors.black38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeek(int index, List<DateTime> days) {
    final total = days.fold<int>(0, (n, d) => n + _of(d).length);

    return Card(
      elevation: 2,
      color: Colors.white,
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ExpansionTile(
        key: ValueKey('${month.month}-$index'),
        shape: const Border(),
        initiallyExpanded: days.any(_isToday),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFDBEAFE),
          child: Text(
            'S${index + 1}',
            style: const TextStyle(
              color: Color(0xFF1D4ED8),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          'Semaine ${index + 1}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Du ${days.first.day} au ${days.last.day}  •  $total rendez-vous',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [for (final day in days) _buildDay(day)],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weeks = _weeks;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F9FF),
        appBar: AppBar(title: const Text('Calendrier')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeader(),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (hasError)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Text('Impossible de charger les rendez-vous.'),
              )
            else
              for (var i = 0; i < weeks.length; i++) _buildWeek(i, weeks[i]),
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
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 68,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${item.data()['timeSlot']}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          title: Text(
                            '${item.data()['patientName']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(_status(item.data())),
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
