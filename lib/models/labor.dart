class Labor {
  final String id;
  final String name;
  final String phone;
  final String skill; // e.g. Mason, Helper, Electrician
  final double dailyWage;
  final DateTime joinDate;
  final bool active;

  Labor({
    required this.id,
    required this.name,
    required this.phone,
    required this.skill,
    required this.dailyWage,
    required this.joinDate,
    this.active = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'skill': skill,
      'dailyWage': dailyWage,
      'joinDate': joinDate.toIso8601String(),
      'active': active,
    };
  }

  factory Labor.fromMap(String id, Map<String, dynamic> map) {
    return Labor(
      id: id,
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      skill: map['skill'] ?? '',
      dailyWage: (map['dailyWage'] ?? 0).toDouble(),
      joinDate: DateTime.tryParse(map['joinDate'] ?? '') ?? DateTime.now(),
      active: map['active'] ?? true,
    );
  }
}
