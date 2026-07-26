class Site {
  final String id;
  final String name;
  final String address;
  final String contractorName;
  final DateTime startDate;
  final String status; // Ongoing, Completed, On Hold
  final double budget;

  Site({
    required this.id,
    required this.name,
    required this.address,
    required this.contractorName,
    required this.startDate,
    this.status = 'Ongoing',
    this.budget = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'address': address,
      'contractorName': contractorName,
      'startDate': startDate.toIso8601String(),
      'status': status,
      'budget': budget,
    };
  }

  factory Site.fromMap(String id, Map<String, dynamic> map) {
    return Site(
      id: id,
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      contractorName: map['contractorName'] ?? '',
      startDate: DateTime.tryParse(map['startDate'] ?? '') ?? DateTime.now(),
      status: map['status'] ?? 'Ongoing',
      budget: (map['budget'] ?? 0).toDouble(),
    );
  }
}
