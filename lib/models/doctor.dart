class Doctor {
  final String id;
  final String fullName;
  final List<String> specialtyIds;
  final String description;
  final double? consultationFee;
  final bool isActive;

  const Doctor({
    required this.id,
    required this.fullName,
    required this.specialtyIds,
    this.description = '',
    this.consultationFee,
    this.isActive = true,
  });

  factory Doctor.fromMap(String id, Map<String, dynamic> data) {
    final specialties = data['specialtyIds'];
    final fee = data['consultationFee'];

    return Doctor(
      id: id,
      fullName: data['fullName'] as String? ?? '',
      specialtyIds: specialties is List
          ? specialties.whereType<String>().toList()
          : [],
      description: data['description'] as String? ?? '',
      consultationFee: fee is num ? fee.toDouble() : null,
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'specialtyIds': specialtyIds,
      'description': description,
      'consultationFee': consultationFee,
      'isActive': isActive,
    };
  }
}
