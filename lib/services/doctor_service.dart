
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/doctor.dart';
import '../models/specialty.dart';

class DoctorService {
  DoctorService._();

  static final DoctorService instance = DoctorService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _specialtiesCollection =>
      _firestore.collection('specialties');

  CollectionReference<Map<String, dynamic>> get _doctorsCollection =>
      _firestore.collection('doctors');

  // Get all active specialties.
  Future<List<Specialty>> getSpecialties() async {
    final snapshot = await _specialtiesCollection
        .where('isActive', isEqualTo: true)
        .get();

    return snapshot.docs
        .map((doc) => Specialty.fromMap(doc.id, doc.data()))
        .toList();
  }

  // Get all active doctors.
  Future<List<Doctor>> getDoctors() async {
    final snapshot = await _doctorsCollection
        .where('isActive', isEqualTo: true)
        .get();

    return snapshot.docs
        .map((doc) => Doctor.fromMap(doc.id, doc.data()))
        .toList();
  }

  // Get active doctors who belong to a specialty.
  Future<List<Doctor>> getDoctorsBySpecialty(String specialtyId) async {
    final snapshot = await _doctorsCollection
        .where('specialtyIds', arrayContains: specialtyId)
        .where('isActive', isEqualTo: true)
        .get();

    return snapshot.docs
        .map((doc) => Doctor.fromMap(doc.id, doc.data()))
        .toList();
  }

  // Add a specialty to Firestore.
  Future<String> addSpecialty(Specialty specialty) async {
    final document = await _specialtiesCollection.add(specialty.toMap());
    return document.id;
  }

  // Add a doctor to Firestore.
  Future<String> addDoctor(Doctor doctor) async {
    final document = await _doctorsCollection.add(doctor.toMap());
    return document.id;
  }

  // Create demo data without overwriting existing documents.
  Future<void> seedDemoDataIfMissing() async {
    final specialties = <String, Specialty>{
      'cardiologie': const Specialty(
        id: 'cardiologie',
        name: 'Cardiologie',
        description: 'Spécialité du cœur',
      ),
      'pediatrie': const Specialty(
        id: 'pediatrie',
        name: 'Pédiatrie',
        description: 'Spécialité médicale des enfants',
      ),
      'dermatologie': const Specialty(
        id: 'dermatologie',
        name: 'Dermatologie',
        description: 'Spécialité de la peau',
      ),
      'consultation_generale': const Specialty(
        id: 'consultation_generale',
        name: 'Consultation générale',
        description: 'Médecine générale',
      ),
    };

    final doctors = <String, Doctor>{
      'cardiologue_1': const Doctor(
        id: 'cardiologue_1',
        fullName: 'Cardiologue 1',
        specialtyIds: ['cardiologie'],
        description: 'Profil de démonstration',
      ),
      'cardiologue_2': const Doctor(
        id: 'cardiologue_2',
        fullName: 'Cardiologue 2',
        specialtyIds: ['cardiologie'],
        description: 'Profil de démonstration',
      ),
      'pediatre_1': const Doctor(
        id: 'pediatre_1',
        fullName: 'Pédiatre 1',
        specialtyIds: ['pediatrie'],
        description: 'Profil de démonstration',
      ),
      'pediatre_2': const Doctor(
        id: 'pediatre_2',
        fullName: 'Pédiatre 2',
        specialtyIds: ['pediatrie'],
        description: 'Profil de démonstration',
      ),
      'dermatologue_1': const Doctor(
        id: 'dermatologue_1',
        fullName: 'Dermatologue 1',
        specialtyIds: ['dermatologie'],
        description: 'Profil de démonstration',
      ),
      'dermatologue_2': const Doctor(
        id: 'dermatologue_2',
        fullName: 'Dermatologue 2',
        specialtyIds: ['dermatologie'],
        description: 'Profil de démonstration',
      ),
      'docteur_1': const Doctor(
        id: 'docteur_1',
        fullName: 'Docteur 1',
        specialtyIds: ['consultation_generale'],
        description: 'Profil de démonstration',
      ),
      'docteur_2': const Doctor(
        id: 'docteur_2',
        fullName: 'Docteur 2',
        specialtyIds: ['consultation_generale'],
        description: 'Profil de démonstration',
      ),
    };

    await _firestore.runTransaction((transaction) async {
      final specialtySnapshots = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      final doctorSnapshots = <String, DocumentSnapshot<Map<String, dynamic>>>{};

      for (final id in specialties.keys) {
        specialtySnapshots[id] =
        await transaction.get(_specialtiesCollection.doc(id));
      }

      for (final id in doctors.keys) {
        doctorSnapshots[id] =
        await transaction.get(_doctorsCollection.doc(id));
      }

      for (final entry in specialties.entries) {
        if (!specialtySnapshots[entry.key]!.exists) {
          transaction.set(
            _specialtiesCollection.doc(entry.key),
            entry.value.toMap(),
          );
        }
      }

      for (final entry in doctors.entries) {
        if (!doctorSnapshots[entry.key]!.exists) {
          transaction.set(
            _doctorsCollection.doc(entry.key),
            entry.value.toMap(),
          );
        }
      }
    });
  }
}
