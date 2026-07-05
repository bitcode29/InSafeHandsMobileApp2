class User {
  const User({
    this.id = 0,
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.emailId = '',
    this.role = '',
    this.designation = '',
    this.userName = '',
    this.contactNo = '',
    this.token = '',
    this.reportingUserId = '',
    this.reportingUserName = '',
    this.profilePic = '',
    this.projectIds = const [],
  });

  final int id;
  final String firstName;
  final String middleName;
  final String lastName;
  final String emailId;
  final String role;
  final String designation;
  final String userName;
  final String contactNo;
  final String reportingUserId;
  final String reportingUserName;
  final String token;
  final String profilePic;
  final List<dynamic> projectIds;

  String get fullName {
    final parts = [firstName, middleName, lastName]
        .where((p) => p.trim().isNotEmpty)
        .toList();
    return parts.isEmpty ? userName : parts.join(' ');
  }

  String get displayRole =>
      designation.trim().isNotEmpty ? designation : role;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: _asInt(json['id']),
      firstName: json['firstName']?.toString() ?? '',
      middleName: json['middelName']?.toString() ??
          json['middleName']?.toString() ??
          '',
      lastName: json['lastName']?.toString() ?? '',
      emailId: json['emailId']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      designation: json['designation']?.toString() ?? '',
      userName: json['userName']?.toString() ?? '',
      contactNo: json['contactNo']?.toString() ?? '',
      reportingUserId: json['reportingUserId']?.toString() ?? '',
      reportingUserName: json['reportingUserName']?.toString() ?? '',
      token: json['token']?.toString() ?? '',
      profilePic: json['profilePic']?.toString() ?? '',
      projectIds: json['projectIds'] is List
          ? List<dynamic>.from(json['projectIds'] as List)
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'middelName': middleName,
        'lastName': lastName,
        'emailId': emailId,
        'role': role,
        'designation': designation,
        'userName': userName,
        'contactNo': contactNo,
        'reportingUserId': reportingUserId,
        'reportingUserName': reportingUserName,
        'token': token,
        'profilePic': profilePic,
        'projectIds': projectIds,
      };

  User copyWith({
    int? id,
    String? firstName,
    String? middleName,
    String? lastName,
    String? emailId,
    String? role,
    String? designation,
    String? userName,
    String? contactNo,
    String? reportingUserId,
    String? reportingUserName,
    String? token,
    String? profilePic,
    List<dynamic>? projectIds,
  }) {
    return User(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      emailId: emailId ?? this.emailId,
      role: role ?? this.role,
      designation: designation ?? this.designation,
      userName: userName ?? this.userName,
      contactNo: contactNo ?? this.contactNo,
      reportingUserId: reportingUserId ?? this.reportingUserId,
      reportingUserName: reportingUserName ?? this.reportingUserName,
      token: token ?? this.token,
      profilePic: profilePic ?? this.profilePic,
      projectIds: projectIds ?? this.projectIds,
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
