/// Modello che rappresenta una candidatura inviata da un candidato.
class JobApplication {
  final String id;
  final String jobId;
  final String firstName;
  final String lastName;
  final String email;
  final String cvFileName;
  final DateTime submittedAt;

  const JobApplication({
    required this.id,
    required this.jobId,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.cvFileName,
    required this.submittedAt,
  });

  String get fullName => '$firstName $lastName';

  factory JobApplication.fromMap(Map<String, dynamic> map) {
    return JobApplication(
      id: map['id'] as String,
      jobId: map['jobId'] as String,
      firstName: map['firstName'] as String,
      lastName: map['lastName'] as String,
      email: map['email'] as String,
      cvFileName: map['cvFileName'] as String,
      submittedAt: DateTime.parse(map['submittedAt'] as String).toLocal(),
    );
  }
}
