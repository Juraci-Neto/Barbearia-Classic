import 'package:flutter/material.dart';
import '../models/appointment_model.dart';
import '../models/barber_model.dart';
import '../models/service_model.dart';
import '../repositories/appointment_repository.dart';

class AppointmentViewModel extends ChangeNotifier {
  final AppointmentRepository _repository;
  AppointmentViewModel(this._repository);

  List<AppointmentModel> _appointments = [];
  List<BarberModel> _barbers = [];
  List<ServiceModel> _services = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<AppointmentModel> get appointments => _appointments;
  List<BarberModel> get barbers => _barbers;
  List<ServiceModel> get services => _services;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadInitialData(int id, {bool isBarber = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getBarbers(),
        _repository.getServices(),
        isBarber
            ? _repository.getAppointmentsByBarber(id)
            : _repository.getAppointments(id),
      ]);
      _barbers = results[0] as List<BarberModel>;
      _services = results[1] as List<ServiceModel>;
      final loaded = results[2] as List<AppointmentModel>;
      _appointments = isBarber
          ? loaded.where((a) => a.barbeiroId == id).toList()
          : loaded;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAppointments(int usuarioId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _appointments = await _repository.getAppointments(usuarioId);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadBarberAppointments(int barbeiroId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repository.getAppointmentsByBarber(barbeiroId);
      _appointments = loaded.where((a) => a.barbeiroId == barbeiroId).toList();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addAppointment(AppointmentModel appointment) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createAppointment(appointment);
      _appointments = [..._appointments, created];
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> editAppointment(int id, AppointmentModel appointment) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateAppointment(id, appointment);
      final index = _appointments.indexWhere((a) => a.id == id);
      if (index != -1) {
        final copyList = List<AppointmentModel>.from(_appointments);
        copyList[index] = updated;
        _appointments = copyList;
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

  Future<bool> removeAppointment(int id) async {
    try {
      await _repository.deleteAppointment(id);
      _appointments = _appointments.where((a) => a.id != id).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> markAsCompleted(
    AppointmentModel appointment, {
    int? currentBarberId,
  }) async {
    if (appointment.id == null) {
      _errorMessage = 'Agendamento sem ID válido.';
      notifyListeners();
      return false;
    }

    if (currentBarberId != null && appointment.barbeiroId != currentBarberId) {
      _errorMessage = 'Você só pode concluir serviços atribuídos a você.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updatedModel = AppointmentModel(
        id: appointment.id,
        usuarioId: appointment.usuarioId,
        barbeiroId: appointment.barbeiroId,
        servicoId: appointment.servicoId,
        barbeiroNome: appointment.barbeiroNome,
        servicoNome: appointment.servicoNome,
        servicoPreco: appointment.servicoPreco,
        dataHora: appointment.dataHora,
        status: 'Concluído',
      );

      final updated =
          await _repository.updateAppointment(appointment.id!, updatedModel);
      final copyList = List<AppointmentModel>.from(_appointments);
      final index = copyList.indexWhere((a) => a.id == appointment.id);
      if (index != -1) {
        copyList[index] = updated.status == 'Concluído' ? updated : updatedModel;
      }
      _appointments = copyList;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}