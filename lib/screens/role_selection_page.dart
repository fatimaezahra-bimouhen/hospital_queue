

import 'package:flutter/material.dart';

class RoleSelectionPage extends StatelessWidget {
  final VoidCallback onPatientTap;
  final VoidCallback onAdminTap;
  final VoidCallback onDisplayTap;

  const RoleSelectionPage({
    super.key,
    required this.onPatientTap,
    required this.onAdminTap,
    required this.onDisplayTap,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Icon(
                    Icons.local_hospital_rounded,
                    size: 65,
                    color: Color(0xFF2563EB),
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'MyTicket',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Votre santé, notre priorité',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 50),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Bienvenue !',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Veuillez choisir votre espace :',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 65,
                  child: ElevatedButton.icon(
                    onPressed: onPatientTap,
                    icon: const Icon(Icons.person_outline),
                    label: const Text(
                      'Espace Patient',
                      style: TextStyle(fontSize: 17),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 65,
                  child: OutlinedButton.icon(
                    onPressed: onAdminTap,
                    icon: const Icon(
                      Icons.admin_panel_settings_outlined,
                    ),
                    label: const Text(
                      'Espace Administration',
                      style: TextStyle(fontSize: 17),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2563EB),
                      side: const BorderSide(
                        color: Color(0xFF2563EB),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 65,
                  child: OutlinedButton.icon(
                    onPressed: onDisplayTap,
                    icon: const Icon(Icons.monitor_rounded),
                    label: const Text(
                      'Affichage public',
                      style: TextStyle(fontSize: 17),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F766E),
                      side: const BorderSide(
                        color: Color(0xFF0F766E),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 45),

                const Text(
                  '© 2026 MyTicket - Tous droits réservés',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
