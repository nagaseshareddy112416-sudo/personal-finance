class UserSession {
  final int userId;
  final String fullName;
  final String? username;
  final String? phoneNumber;
  final String? email;
  final String token;
  final String refreshToken;
  final double? monthlySalary;
  final int? salaryCreditDay;

  UserSession({
    required this.userId,
    required this.fullName,
    this.username,
    this.phoneNumber,
    this.email,
    required this.token,
    required this.refreshToken,
    this.monthlySalary,
    this.salaryCreditDay,
  });

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      userId: json['userId'] as int? ?? 0,
      fullName: json['fullName'] as String? ?? 'User',
      username: json['username'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      email: json['email'] as String?,
      token: json['token'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      monthlySalary: (json['monthlySalary'] as num?)?.toDouble(),
      salaryCreditDay: json['salaryCreditDay'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'fullName': fullName,
      'username': username,
      'phoneNumber': phoneNumber,
      'email': email,
      'token': token,
      'refreshToken': refreshToken,
      'monthlySalary': monthlySalary,
      'salaryCreditDay': salaryCreditDay,
    };
  }

  UserSession copyWith({
    int? userId,
    String? fullName,
    String? username,
    String? phoneNumber,
    String? email,
    String? token,
    String? refreshToken,
    double? monthlySalary,
    int? salaryCreditDay,
  }) {
    return UserSession(
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      token: token ?? this.token,
      refreshToken: refreshToken ?? this.refreshToken,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      salaryCreditDay: salaryCreditDay ?? this.salaryCreditDay,
    );
  }
}
