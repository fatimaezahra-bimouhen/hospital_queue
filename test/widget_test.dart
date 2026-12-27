import 'package:flutter_test/flutter_test.dart';
import 'package:hospital_queue/models/doctor.dart';
import 'package:hospital_queue/models/specialty.dart';

void main() {
  test('Doctor.fromMap lit les données et ignore les valeurs invalides', () {
    final doctor = Doctor.fromMap('d1', {
      'fullName': 'Docteur Test',
      'specialtyIds': ['cardiologie', 5],
      'consultationFee': 200,
    });

    expect(doctor.fullName, 'Docteur Test');
    expect(doctor.specialtyIds, ['cardiologie']);
    expect(doctor.consultationFee, 200.0);
    expect(doctor.isActive, true);
  });

  test('Doctor.fromMap applique les valeurs par défaut', () {
    final doctor = Doctor.fromMap('d2', {});

    expect(doctor.fullName, '');
    expect(doctor.specialtyIds, isEmpty);
    expect(doctor.consultationFee, isNull);
  });

  test('Specialty conserve ses données après toMap puis fromMap', () {
    const specialty = Specialty(id: 's1', name: 'Cardiologie');
    final copy = Specialty.fromMap('s1', specialty.toMap());

    expect(copy.name, 'Cardiologie');
    expect(copy.isActive, true);
  });
}
