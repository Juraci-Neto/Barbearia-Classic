import '../services/api_service.dart';

class AuthRepository {
  final ApiService _apiService;

  AuthRepository(this._apiService);

  Future login(String email, String senha) async {
    final response = await _apiService.post('/login', {
      'email': email,
      'senha': senha,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  Future register({
    required String nome,
    required String email,
    required String senha,
    String telefone = '',
  }) async {
    final response = await _apiService.post('/usuarios', {
      'nome': nome,
      'email': email,
      'senha': senha,
      'telefone': telefone,
    });
    return Map<String, dynamic>.from(response as Map);
  }

  Future registerBarber({
    required String nome,
    required String especialidade,
    required String email,
    required String senha,
    String telefone = '',
  }) async {
    final response = await _apiService.post('/barbeiros/cadastro', {
      'nome': nome,
      'especialidade': especialidade,
      'email': email,
      'senha': senha,
      'telefone': telefone,
      'role': 'barbeiro',
    });
    return Map<String, dynamic>.from(response as Map);
  }

  Future<String> recoverPassword(String email, {String novaSenha = ''}) async {
    final payload = <String, dynamic>{'email': email.trim()};
    if (novaSenha.trim().isNotEmpty) {
      payload['nova_senha'] = novaSenha.trim();
    }

    final response = await _apiService.post('/recuperar-senha', payload);
    final data = Map<String, dynamic>.from(response as Map);
    return (data['mensagem'] ?? 'Instruções enviadas.').toString();
  }

  Future<void> logout() async {
    await _apiService.post('/logout', {});
  }
}