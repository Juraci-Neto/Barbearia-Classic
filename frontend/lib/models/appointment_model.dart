class AppointmentModel {
  final int? id;
  final int usuarioId;
  final int barbeiroId;
  final int servicoId;
  final String? barbeiroNome;
  final String? servicoNome;
  final double? servicoPreco;
  final String dataHora;
  final String status;

  AppointmentModel({
    this.id,
    required this.usuarioId,
    required this.barbeiroId,
    required this.servicoId,
    this.barbeiroNome,
    this.servicoNome,
    this.servicoPreco,
    required this.dataHora,
    this.status = 'Agendado',
  });

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    return AppointmentModel(
      id: json['id'],
      usuarioId: json['usuario_id'],
      barbeiroId: json['barbeiro_id'],
      servicoId: json['servico_id'],
      barbeiroNome: json['barbeiro_nome'],
      servicoNome: json['servico_nome'],
      servicoPreco: json['servico_preco'] != null
          ? (json['servico_preco'] as num).toDouble()
          : null,
      dataHora: json['data_hora'],
      status: json['status'] ?? 'Agendado',
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'usuario_id': usuarioId,
        'barbeiro_id': barbeiroId,
        'servico_id': servicoId,
        'data_hora': dataHora,
        'status': status,
      };
}