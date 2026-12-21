class NotificationItem {
  final int id;
  final String title;
  final String description;
  final String category; // 'Bill', 'Budget', 'Expense', 'Savings', 'General'
  final String? relatedScreen;
  final bool isRead;
  final DateTime createdAt;

  NotificationItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    this.relatedScreen,
    required this.isRead,
    required this.createdAt,
  });

  String get message => description;
  String? get actionScreen => relatedScreen;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? (json['message'] as String? ?? ''),
      category: json['category'] as String? ?? 'General',
      relatedScreen: json['relatedScreen'] as String? ?? (json['actionScreen'] as String?),
      isRead: json['isRead'] as bool? ?? false,
      createdAt: _parseUtcToLocal(json['createdAt']?.toString()),
    );
  }

  static DateTime _parseUtcToLocal(String? raw) {
    if (raw == null || raw.isEmpty) return DateTime.now();
    // Backend stores CreatedAt as DateTime.UtcNow; ensure UTC before converting to local time
    final hasOffset = raw.endsWith('Z') || raw.contains('+') || (raw.length > 10 && raw.indexOf('-', 10) != -1);
    final normalized = hasOffset ? raw : '${raw}Z';
    final parsed = DateTime.tryParse(normalized);
    if (parsed == null) return DateTime.now();
    return parsed.isUtc ? parsed.toLocal() : DateTime.utc(
      parsed.year, parsed.month, parsed.day,
      parsed.hour, parsed.minute, parsed.second, parsed.millisecond,
    ).toLocal();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'category': category,
      'relatedScreen': relatedScreen,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  NotificationItem copyWith({
    int? id,
    String? title,
    String? description,
    String? category,
    String? relatedScreen,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      relatedScreen: relatedScreen ?? this.relatedScreen,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
