import 'dart:convert';

class Job {
  final String id;
  final String companyId;
  final String title;
  final String description;
  final DateTime createdAt;

  const Job({
    required this.id,
    required this.companyId,
    required this.title,
    required this.description,
    required this.createdAt,
  });

  Map<String, dynamic> toMap(){
    return{
      'id': id,
      'companyId': companyId,
      'title': title,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Job.fromMap(Map<String, dynamic> map){
    return Job(
      id: map['id'] as String,
      companyId: map['companyId'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory Job.fromJson(String source) =>
      Job.fromMap(jsonDecode(source) as Map<String, dynamic>);

  Job copyWith({
    String? id,
    String? companyId,
    String? title,
    String? description,
    DateTime? createdAt,
  }){
    return Job(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
