import 'dart:convert';

class Application {
  final String id;
  final String jobId;
  final String firstName;
  final String lastName;
  final String email;
  final String cvFileName;
  final DateTime submittedAt;

  const Application({
    required this.id,
    required this.jobId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.cvFileName,
    required this.submittedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'jobId': jobId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'cvFileName': cvFileName,
      'submittedAt': submittedAt.toIso8601String(),
    };
  }

  factory Application.fromMap(Map<String, dynamic> map) {
    return Application(
      id: map['id'] as String,
      jobId: map['jobId'] as String,
      firstName: map['firstName'] as String,
      lastName: map['lastName'] as String,
      email: map['email'] as String,
      cvFileName: map['cvFileName'] as String,
      submittedAt: DateTime.parse(map['submittedAt'] as String),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory Application.fromJson(String source) =>
      Application.fromMap(jsonDecode(source) as Map<String, dynamic>);

  Application copyWith({
    String? id,
    String? jobId,
    String? firstName,
    String? lastName,
    String? email,
    String? cvFileName,
    DateTime? submittedAt,
  }) {
    return Application(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      cvFileName: cvFileName ?? this.cvFileName,
      submittedAt: submittedAt ?? this.submittedAt,
    );
  }
}
