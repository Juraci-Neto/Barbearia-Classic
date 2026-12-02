import 'package:flutter/material.dart';
import '../repositories/barber_repository.dart';

class BarberViewModel extends ChangeNotifier {
  final BarberRepository _repository;

  BarberViewModel(this._repository);

  List _barbers = [];
  bool _isLoading = false;
  String? _errorMessage;

  List get barbers => _barbers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadBarbers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _barbers = await _repository.getBarbers();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}