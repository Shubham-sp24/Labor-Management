enum AdvanceType { labor, site }

class Advance {
  final String id;
  final AdvanceType type;
  final String refId; // laborId or siteId
  final String refName; // labor name or site name
  final double amount;
  final DateTime date;
  final String note;
  final bool settled;

  Advance({
    required this.id,
    required this.type,
    required this.refId,
    required this.refName,
    required this.amount,
    required this.date,
    this.note = '',
    this.settled = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type == AdvanceType.labor ? 'labor' : 'site',
      'refId': refId,
      'refName': refName,
      'amount': amount,
      'date': date.toIso8601String(),
      'note': note,
      'settled': settled,
    };
  }

  factory Advance.fromMap(String id, Map<String, dynamic> map) {
    return Advance(
      id: id,
      type: (map['type'] == 'site') ? AdvanceType.site : AdvanceType.labor,
      refId: map['refId'] ?? '',
      refName: map['refName'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      note: map['note'] ?? '',
      settled: map['settled'] ?? false,
    );
  }
}
