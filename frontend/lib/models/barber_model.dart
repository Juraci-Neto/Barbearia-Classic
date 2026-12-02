class BarberModel {
  final int id;
  final String nome;
  final String especialidade;

  BarberModel({
    required this.id,
    required this.nome,
    required this.especialidade,
  });

  factory BarberModel.fromJson(Map<String, dynamic> json) {
    return BarberModel(
      id: json['id'],
      nome: json['nome'],
      especialidade: json['especialidade'],
    );
  }
}