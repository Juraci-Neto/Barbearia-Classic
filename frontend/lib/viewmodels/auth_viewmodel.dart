import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../services/api_service.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;
  final ApiService? _apiService;

  AuthViewModel(this._repository, [this._apiService]);

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  String? _statusMessage;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get statusMessage => _statusMessage;

  bool get isBarber {
    final role = (_currentUser?.role ?? '').trim().toLowerCase();
    return role == 'barbeiro' || role == 'barber';
  }

  Future<bool> login(String email, String senha) async {
    _isLoading = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();

    try {
      final res = await _repository.login(email.trim(), senha);
      if (res['token'] != null && _apiService != null) {
        _apiService.setToken(res['token'].toString());
      }
      final userJson = (res['usuario'] ?? res) as Map<String, dynamic>;
      _currentUser = UserModel.fromJson(userJson);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String nome,
    required String email,
    required String senha,
    String telefone = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();

    try {
      final res = await _repository.register(
        nome: nome.trim(),
        email: email.trim(),
        senha: senha,
        telefone: telefone.trim(),
      );
      if (res['token'] != null && _apiService != null) {
        _apiService.setToken(res['token'].toString());
      }
      if (res['usuario'] is Map<String, dynamic>) {
        _currentUser = UserModel.fromJson(res['usuario'] as Map<String, dynamic>);
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> registerBarber({
    required String nome,
    required String especialidade,
    required String email,
    required String senha,
    String telefone = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();

    try {
      final res = await _repository.registerBarber(
        nome: nome.trim(),
        especialidade: especialidade.trim(),
        email: email.trim(),
        senha: senha,
        telefone: telefone.trim(),
      );
      if (res['token'] != null && _apiService != null) {
        _apiService.setToken(res['token'].toString());
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> recoverPassword(
    String email, {
    String novaSenha = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();

    try {
      final msg = await _repository.recoverPassword(
        email.trim(),
        novaSenha: novaSenha.trim(),
      );
      _statusMessage = msg;
      return msg;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.logout();
    } catch (_) {}
    if (_apiService != null) {
      _apiService.setToken(null);
    }
    _currentUser = null;
    _statusMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}