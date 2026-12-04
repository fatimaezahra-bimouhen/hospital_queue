
import 'package:flutter/material.dart';

import '../models/ticket.dart';
import '../services/queue_service.dart';

class PatientPage extends StatefulWidget {
  const PatientPage({super.key});

  @override
  State<PatientPage> createState() => _PatientPageState();
}

class _PatientPageState extends State<PatientPage> {
  final QueueService queueService = QueueService.instance;

  int? selectedService;
  Ticket? myTicket;

  bool isCreatingTicket = false;

  final List<String> services = [
    'Consultation générale',
    'Pédiatrie',
    'Cardiologie',
    'Ophtalmologie',
    'Dermatologie',
    'ORL',
    'Gynécologie',
    'Dentisterie',
    'Analyses médicales',
  ];

  final List<IconData> serviceIcons = [
    Icons.medical_services_outlined,
    Icons.child_care,
    Icons.favorite_border,
    Icons.remove_red_eye_outlined,
    Icons.face_retouching_natural,
    Icons.hearing,
    Icons.pregnant_woman,
    Icons.medical_information_outlined,
    Icons.biotech,
  ];

  @override
  void initState() {
    super.initState();

    myTicket = queueService.myTicket;
    queueService.addListener(_refresh);
  }

  @override
  void dispose() {
    queueService.removeListener(_refresh);
    super.dispose();
  }

  // Refresh the screen when Firestore data changes.
  void _refresh() {
    if (mounted) {
      setState(() {
        myTicket = queueService.myTicket;
      });
    }
  }

  // Get the latest version of the current patient's ticket.
  Ticket? get displayedTicket {
    if (myTicket == null) return null;

    for (final ticket in queueService.tickets) {
      if (ticket.id == myTicket!.id) {
        return ticket;
      }
    }

    return myTicket;
  }

  // Calculate the patient's position in the waiting queue.
  int get positionInQueue {
    final ticket = displayedTicket;

    if (ticket == null || ticket.status != 'En attente') {
      return 0;
    }

    final waitingTickets = queueService.tickets
        .where(
          (t) =>
      t.status == 'En attente' &&
          t.service == ticket.service,
    )
        .toList();

    final index = waitingTickets.indexWhere(
          (t) => t.id == ticket.id,
    );

    return index == -1 ? 0 : index + 1;
  }

  // Create a new patient ticket.
  Future<void> takeTicket() async {
    if (selectedService == null || isCreatingTicket) return;

    setState(() {
      isCreatingTicket = true;
    });

    try {
      final newTicket = await queueService.createTicket(
        service: services[selectedService!],
      );

      if (!mounted) return;

      setState(() {
        myTicket = newTicket;
        selectedService = null;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible de créer le ticket : $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCreatingTicket = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticket = displayedTicket;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Espace Patient',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bienvenue, Patient !',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Choisissez votre service médical :',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 20),

            RadioGroup<int>(
              groupValue: selectedService,
              onChanged: (value) {
                setState(() {
                  selectedService = value;
                });
              },
              child: Column(
                children: List.generate(services.length, (index) {
                  final isSelected = selectedService == index;

                  return Card(
                    color: isSelected
                        ? const Color(0xFFDBEAFE)
                        : Colors.white,
                    child: RadioListTile<int>(
                      value: index,
                      enabled: true,
                      activeColor: const Color(0xFF2563EB),
                      title: Text(
                        services[index],
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      secondary: Icon(
                        serviceIcons[index],
                        color: const Color(0xFF2563EB),
                        size: 28,
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: selectedService != null && !isCreatingTicket
                    ? takeTicket
                    : null,
                icon: isCreatingTicket
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(
                  Icons.confirmation_number_outlined,
                ),
                label: Text(
                  isCreatingTicket
                      ? 'Création en cours...'
                      : 'Prendre un ticket',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.grey.shade600,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            if (ticket != null) ...[
              const SizedBox(height: 25),

              Card(
                color: const Color(0xFFDBEAFE),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.confirmation_number,
                        size: 40,
                        color: Color(0xFF2563EB),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Votre dernier ticket',
                        style: TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ticket.number,
                        style: const TextStyle(
                          fontSize: 35,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                      const Divider(height: 30),
                      Text(
                        'Service : ${ticket.service}',
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Statut : ${ticket.status}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: ticket.status == 'En attente'
                              ? Colors.orange
                              : ticket.status == 'En cours'
                              ? Colors.blue
                              : Colors.green,
                        ),
                      ),
                      const SizedBox(height: 15),

                      if (ticket.status == 'En attente')
                        Column(
                          children: [
                            const Text(
                              'Veuillez patienter, votre tour approche.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.orange),
                            ),
                            const SizedBox(height: 15),
                            const Divider(),
                            const Text(
                              'Votre position dans la file',
                              style: TextStyle(fontSize: 15),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '$positionInQueue',
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ],
                        )
                      else if (ticket.status == 'En cours')
                        const Text(
                          "C'est votre tour ! Présentez-vous au service.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      else
                        const Text(
                          'Votre consultation est terminée.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
