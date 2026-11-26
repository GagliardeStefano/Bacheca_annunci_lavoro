/// Modello che rappresenta un annuncio di lavoro.
class Job {
  final String id;
  final String companyId;
  final String companyName;
  final String title;
  final String description;
  final DateTime createdAt;
  final int? applicationsCount;

  const Job({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.title,
    required this.description,
    required this.createdAt,
    this.applicationsCount,
  });

  factory Job.fromMap(Map<String, dynamic> map) {
    return Job(
      id: map['id'] as String,
      companyId: map['companyId'] as String,
      companyName: (map['companyName'] as String?) ?? 'Azienda sconosciuta',
      title: map['title'] as String,
      description: map['description'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String).toLocal(),
      applicationsCount: map['applicationsCount'] as int?,
    );
  }
}
