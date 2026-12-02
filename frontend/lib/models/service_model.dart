class ServiceModel {
  final int id;
  final String nome;
  final double preco;
  final int duracaoMinutos;

  ServiceModel({
    required this.id,
    required this.nome,
    required this.preco,
    required this.duracaoMinutos,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      id: json['id'],
      nome: json['nome'],
      preco: (json['preco'] as num).toDouble(),
      duracaoMinutos: json['duracao_minutos'],
    );
  }
}