class Expense {
  final String id;
  final String siteId;
  final String siteName;
  final String category; // Material, Transport, Food, Misc
  final double amount;
  final DateTime date;
  final String description;

  Expense({
    required this.id,
    required this.siteId,
    required this.siteName,
    required this.category,
    required this.amount,
    required this.date,
    this.description = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'siteId': siteId,
      'siteName': siteName,
      'category': category,
      'amount': amount,
      'date': date.toIso8601String(),
      'description': description,
    };
  }

  factory Expense.fromMap(String id, Map<String, dynamic> map) {
    return Expense(
      id: id,
      siteId: map['siteId'] ?? '',
      siteName: map['siteName'] ?? '',
      category: map['category'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      description: map['description'] ?? '',
    );
  }
}
