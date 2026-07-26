class Assignment {
  final String id;
  final String laborId;
  final String laborName;
  final String siteId;
  final String siteName;
  final DateTime assignedDate;
  final DateTime? unassignedDate;
  final bool active;

  Assignment({
    required this.id,
    required this.laborId,
    required this.laborName,
    required this.siteId,
    required this.siteName,
    required this.assignedDate,
    this.unassignedDate,
    this.active = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'laborId': laborId,
      'laborName': laborName,
      'siteId': siteId,
      'siteName': siteName,
      'assignedDate': assignedDate.toIso8601String(),
      'unassignedDate': unassignedDate?.toIso8601String(),
      'active': active,
    };
  }

  factory Assignment.fromMap(String id, Map<String, dynamic> map) {
    return Assignment(
      id: id,
      laborId: map['laborId'] ?? '',
      laborName: map['laborName'] ?? '',
      siteId: map['siteId'] ?? '',
      siteName: map['siteName'] ?? '',
      assignedDate:
          DateTime.tryParse(map['assignedDate'] ?? '') ?? DateTime.now(),
      unassignedDate: map['unassignedDate'] != null
          ? DateTime.tryParse(map['unassignedDate'])
          : null,
      active: map['active'] ?? true,
    );
  }
}
