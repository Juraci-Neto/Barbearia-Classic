import '../models/appointment_model.dart';
import '../models/barber_model.dart';
import '../models/service_model.dart';
import '../services/api_service.dart';

class AppointmentRepository {
  final ApiService _apiService;
  AppointmentRepository(this._apiService);

  Future<List<BarberModel>> getBarbers() async {
    final List<dynamic> data = await _apiService.get('/barbeiros');
    return data.map((e) => BarberModel.fromJson(e)).toList();
  }

  Future<List<ServiceModel>> getServices() async {
    final List<dynamic> data = await _apiService.get('/servicos');
    return data.map((e) => ServiceModel.fromJson(e)).toList();
  }

  Future<List<AppointmentModel>> getAppointments(int usuarioId) async {
    final List<dynamic> data = await _apiService.get('/agendamentos?usuario_id=$usuarioId');
    return data.map((e) => AppointmentModel.fromJson(e)).toList();
  }

  Future<AppointmentModel> createAppointment(AppointmentModel appointment) async {
    final data = await _apiService.post('/agendamentos', appointment.toJson());
    return AppointmentModel.fromJson(data);
  }

  Future<AppointmentModel> updateAppointment(int id, AppointmentModel appointment) async {
    final data = await _apiService.put('/agendamentos/$id', appointment.toJson());
    return AppointmentModel.fromJson(data);
  }

  Future<void> deleteAppointment(int id) async {
    await _apiService.delete('/agendamentos/$id');
  }

  Future<List<AppointmentModel>> getAppointmentsByBarber(int barbeiroId) async {
  final List<dynamic> data =
      await _apiService.get('/agendamentos?barbeiro_id=$barbeiroId');
  return data
      .map((e) => AppointmentModel.fromJson(Map<String, dynamic>.from(e as Map)))
      .where((a) => a.barbeiroId == barbeiroId)
      .toList();
}
}