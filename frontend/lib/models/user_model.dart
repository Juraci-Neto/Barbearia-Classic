class UserModel {
  final int id;
  final String nome;
  final String email;
  final String telefone;
  final String role;
  final String? especialidade;

  UserModel({
    required this.id,
    required this.nome,
    required this.email,
    this.telefone = '',
    this.role = 'cliente',
    this.especialidade,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      nome: (json['nome'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      telefone: (json['telefone'] ?? '').toString(),
      role: (json['role'] ?? 'cliente').toString(),
      especialidade: json['especialidade']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'email': email,
      'telefone': telefone,
      'role': role,
      if (especialidade != null) 'especialidade': especialidade,
    };
  }
}