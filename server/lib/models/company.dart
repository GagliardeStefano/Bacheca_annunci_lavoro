import 'dart:convert';

class Company {
  final String id;
  final String name;
  final String email;
  final String passwordHash;

  const Company({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
  });

  Map<String, dynamic> toMap(){
    return{
      'id': id,
      'name': name,
      'email': email,
      'passwordHash': passwordHash,
    };
  }

  /// Serializzazione pubblica senza passwordHash per le risposte API.
  Map<String, dynamic> toPublicMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
    };
  }

  factory Company.fromMap(Map<String, dynamic> map){
    return Company(
      id: map['id'] as String,
      name: map['name'] as String,
      email: map['email'] as String,
      passwordHash: map['passwordHash'] as String,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory Company.fromJson(String source) =>
      Company.fromMap(jsonDecode(source) as Map<String, dynamic>);

  Company copyWith({
    String? id,
    String? name,
    String? email,
    String? passwordHash,
  }){
    return Company(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
    );
  }
}
