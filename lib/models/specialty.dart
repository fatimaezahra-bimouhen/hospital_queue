class Specialty {
  final String id;
  final String name;
  final String description;
  final bool isActive;

  const Specialty({
    required this.id,
    required this.name,
    this.description = '',
    this.isActive = true,
  });

  factory Specialty.fromMap(String id, Map<String, dynamic> data) {
    return Specialty(
      id: id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'isActive': isActive,
    };
  }
}
