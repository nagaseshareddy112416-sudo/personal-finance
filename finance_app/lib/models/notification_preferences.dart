class NotificationPreferences {
  final bool billReminders;
  final bool budgetAlerts;
  final bool expenseNotifications;
  final bool savingsAlerts;
  final bool dailySummary;
  final bool weeklySummary;

  NotificationPreferences({
    this.billReminders = true,
    this.budgetAlerts = true,
    this.expenseNotifications = true,
    this.savingsAlerts = true,
    this.dailySummary = true,
    this.weeklySummary = true,
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      billReminders: json['billReminders'] as bool? ?? true,
      budgetAlerts: json['budgetAlerts'] as bool? ?? true,
      expenseNotifications: json['expenseNotifications'] as bool? ?? true,
      savingsAlerts: json['savingsAlerts'] as bool? ?? true,
      dailySummary: json['dailySummary'] as bool? ?? true,
      weeklySummary: json['weeklySummary'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'billReminders': billReminders,
      'budgetAlerts': budgetAlerts,
      'expenseNotifications': expenseNotifications,
      'savingsAlerts': savingsAlerts,
      'dailySummary': dailySummary,
      'weeklySummary': weeklySummary,
    };
  }

  NotificationPreferences copyWith({
    bool? billReminders,
    bool? budgetAlerts,
    bool? expenseNotifications,
    bool? savingsAlerts,
    bool? dailySummary,
    bool? weeklySummary,
  }) {
    return NotificationPreferences(
      billReminders: billReminders ?? this.billReminders,
      budgetAlerts: budgetAlerts ?? this.budgetAlerts,
      expenseNotifications: expenseNotifications ?? this.expenseNotifications,
      savingsAlerts: savingsAlerts ?? this.savingsAlerts,
      dailySummary: dailySummary ?? this.dailySummary,
      weeklySummary: weeklySummary ?? this.weeklySummary,
    );
  }
}
