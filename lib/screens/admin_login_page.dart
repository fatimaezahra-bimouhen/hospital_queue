import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/specialty.dart';
import '../services/doctor_service.dart';
import 'admin_page.dart';

// Compte général : accès à toutes les spécialités.
const String _generalAdminEmail = 'admin@myticket.ma';

// Comptes de réception : une adresse par spécialité.
const Map<String, String> _specialtyAccounts = {
  'cardiologie@myticket.ma': 'cardiologie',
  'pediatrie@myticket.ma': 'pediatrie',
  'dermatologie@myticket.ma': 'dermatologie',
  'generale@myticket.ma': 'consultation_generale',
};

// Demande une connexion avant d'ouvrir l'espace administration.
class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignedIn = false;
  bool _isLoading = false;
  bool _hidePassword = true;
  String? _error;
  Specialty? _specialty;

  Future<void> _signIn() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final email = _emailController.text.trim().toLowerCase();
      final specialtyId = _specialtyAccounts[email];
      Specialty? specialty;

      if (specialtyId != null) {
        try {
          final all = await DoctorService.instance.getSpecialties();
          for (final item in all) {
            if (item.id == specialtyId) specialty = item;
          }
        } catch (_) {
          // Traité ci-dessous comme une spécialité introuvable.
        }
      }

      final isAllowed = specialty != null || email == _generalAdminEmail;

      if (!mounted || !isAllowed) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          _error = specialtyId != null
              ? 'Spécialité introuvable. Vérifiez la connexion.'
              : 'Ce compte n’a pas accès à l’administration.';
        });
        return;
      }

      setState(() {
        _specialty = specialty;
        _isSignedIn = true;
        _isLoading = false;
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.code == 'network-request-failed'
            ? 'Pas de connexion réseau.'
            : e.code == 'invalid-credential' ||
            e.code == 'wrong-password' ||
            e.code == 'user-not-found' ||
            e.code == 'invalid-email'
            ? 'E-mail ou mot de passe incorrect.'
            : 'Connexion impossible (${e.code}).';
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    // Déconnexion en quittant l'espace administration.
    if (_isSignedIn) FirebaseAuth.instance.signOut();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isSignedIn) {
      final specialty = _specialty;

      return specialty == null
          ? const AdminPage()
          : SpecialtyDoctorsPage(specialty: specialty);
    }

    return Directionality(textDirection: TextDirection.ltr, child: Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF102B69), Color(0xFF2563EB), Color(0xFF60A5FA)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      children: [
                        const CircleAvatar(
                          radius: 44,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.local_hospital_rounded,
                            size: 52,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'MyTicket',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          'Espace Administration',
                          style: TextStyle(fontSize: 16, color: Colors.white70),
                        ),
                        const SizedBox(height: 28),
                        _buildForm(),
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned(
                top: 4,
                left: 4,
                child: BackButton(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF1F5F9),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _buildForm() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Connexion',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              decoration: _decoration('Adresse e-mail', Icons.email_outlined),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: _hidePassword,
              onSubmitted: (_) => _signIn(),
              decoration: _decoration(
                'Mot de passe',
                Icons.lock_outline,
                suffix: IconButton(
                  tooltip: _hidePassword ? 'Afficher' : 'Masquer',
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isLoading ? null : _signIn,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
                  : const Text('Se connecter', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
