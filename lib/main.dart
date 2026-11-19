

import 'package:flutter/material.dart';

import 'screens/role_selection_page.dart';
import 'screens/patient_page.dart';
import 'screens/admin_page.dart';

void main() {
  runApp(const HospitalQueueApp());
}

class HospitalQueueApp extends StatelessWidget {
  const HospitalQueueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hospital Queue',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1769AA),
        ),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (navigatorContext) {
          return RoleSelectionPage(
            onPatientTap: () {
              Navigator.of(navigatorContext).push(
                MaterialPageRoute(
                  builder: (_) => const PatientPage(),
                ),
              );
            },
            onAdminTap: () {
              Navigator.of(navigatorContext).push(
                MaterialPageRoute(
                  builder: (_) => const AdminPage(),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
