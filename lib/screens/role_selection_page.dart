
import 'package:flutter/material.dart';

class RoleSelectionPage extends StatefulWidget {
  final VoidCallback onPatientTap;
  final VoidCallback onAdminTap;

  const RoleSelectionPage({
    super.key,
    required this.onPatientTap,
    required this.onAdminTap,
  });

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  bool isArabic = false;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Hospital Queue'),
          actions: [
            TextButton(
              onPressed: () {
                setState(() {
                  isArabic = !isArabic;
                });
              },
              child: Text(
                isArabic ? 'Français 🇫🇷' : 'العربية 🇲🇦',
              ),
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.local_hospital,
                  size: 75,
                  color: Colors.blue,
                ),
                const SizedBox(height: 20),
                Text(
                  isArabic ? 'مرحبا بك' : 'Bienvenue',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 35),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: widget.onPatientTap,
                    icon: const Icon(Icons.person),
                    label: Text(
                      isArabic ? 'فضاء المريض' : 'Espace Patient',
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton.icon(
                    onPressed: widget.onAdminTap,
                    icon: const Icon(Icons.admin_panel_settings),
                    label: Text(
                      isArabic ? 'فضاء الإدارة' : 'Espace Admin',
                    ),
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
