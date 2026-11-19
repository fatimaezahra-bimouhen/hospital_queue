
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

  final List<String> services = [
    'Consultation générale',
    'Pédiatrie',
    'Cardiologie',
  ];

  @override
  void initState() {
    super.initState();
    queueService.addListener(_refresh);
  }

  @override
  void dispose() {
    queueService.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  Ticket? get displayedTicket {
    if (myTicket == null) return null;

    for (final ticket in queueService.tickets) {
      if (ticket.id == myTicket!.id) {
        return ticket;
      }
    }

    return myTicket;
  }

  void takeTicket() {
    if (selectedService == null) return;

    setState(() {
      myTicket = queueService.createTicket(
        service: services[selectedService!],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final ticket = displayedTicket;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Patient'),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Bienvenue, Patient !',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Choisissez votre service médical :',
              style: TextStyle(fontSize: 18),
            ),

            const SizedBox(height: 15),

            ...List.generate(services.length, (index) {
              return Card(
                child: RadioListTile<int>(
                  title: Text(services[index]),
                  value: index,
                  groupValue: selectedService,
                  onChanged: myTicket == null
                      ? (value) {
                    setState(() {
                      selectedService = value;
                    });
                  }
                      : null,
                ),
              );
            }),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,

              child: ElevatedButton(
                onPressed: myTicket == null &&
                    selectedService != null
                    ? takeTicket
                    : null,

                child: const Text('Prendre un ticket'),
              ),
            ),

            if (ticket != null) ...[
              const SizedBox(height: 25),

              Card(
                color: Colors.blue.shade50,

                child: Padding(
                  padding: const EdgeInsets.all(20),

                  child: Column(
                    children: [
                      const Text(
                        'Votre numéro de ticket',
                        style: TextStyle(fontSize: 18),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        ticket.number,
                        style: const TextStyle(
                          fontSize: 35,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),

                      const SizedBox(height: 15),

                      Text(
                        'Service : ${ticket.service}',
                        style: const TextStyle(fontSize: 16),
                      ),

                      const SizedBox(height: 10),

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
                        const Text(
                          'Veuillez patienter, votre tour approche.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.orange,
                          ),
                        )
                      else if (ticket.status == 'En cours')
                        const Text(
                          'C’est votre tour ! Présentez-vous au service.',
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
                          ),
                        ),

                      const SizedBox(height: 15),

                      Text(
                        'Votre position : ${int.parse(ticket.number.substring(1)) - 24}',
                        style: const TextStyle(
                          fontSize: 16,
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
