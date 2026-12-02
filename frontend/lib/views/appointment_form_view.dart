import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/appointment_model.dart';
import '../models/barber_model.dart';
import '../models/service_model.dart';
import '../viewmodels/appointment_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';

class AppointmentFormView extends StatefulWidget {
  final AppointmentModel? existingAppointment;

  const AppointmentFormView({
    super.key,
    AppointmentModel? appointment,
    AppointmentModel? existingAppointment,
  }) : existingAppointment = existingAppointment ?? appointment;

  @override
  State<AppointmentFormView> createState() => _AppointmentFormViewState();
}

class _AppointmentFormViewState extends State<AppointmentFormView> {
  static const Color _goldColor = Color(0xFFD4AF37);

  int? _selectedBarberId;
  int? _selectedServiceId;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAppointment;
    if (existing != null) {
      _selectedBarberId = existing.barbeiroId;
      _selectedServiceId = existing.servicoId;

      final parts = (existing.dataHora ?? '').trim().split(' ');
      if (parts.isNotEmpty) {
        final parsedDate = DateTime.tryParse(parts[0]);
        if (parsedDate != null) {
          _selectedDate = parsedDate;
        }
      }
      if (parts.length > 1) {
        final timeParts = parts[1].split(':');
        if (timeParts.length >= 2) {
          final hour = int.tryParse(timeParts[0]);
          final minute = int.tryParse(timeParts[1]);
          if (hour != null && minute != null) {
            _selectedTime = TimeOfDay(hour: hour, minute: minute);
          }
        }
      }
    }
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final min = time.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }

  String _formatDateTime(DateTime date, TimeOfDay time) {
    return '${_formatDate(date)} ${_formatTime(time)}';
  }

  bool _isDateTimeReserved({
    required List<AppointmentModel> appointments,
    required int? barberId,
    required String formattedDateTime,
  }) {
    if (barberId == null || formattedDateTime.trim().isEmpty) return false;

    return appointments.any((item) {
      if (widget.existingAppointment?.id != null &&
          item.id == widget.existingAppointment!.id) {
        return false;
      }
      final sameBarber = item.barbeiroId == barberId;
      final sameDateTime = (item.dataHora ?? '').trim() == formattedDateTime.trim();
      final status = (item.status ?? '').trim().toLowerCase();
      final isActive = status != 'cancelado';
      return sameBarber && sameDateTime && isActive;
    });
  }

  List<String> _reservedTimesForSelectedBarberAndDate(
    List<AppointmentModel> appointments,
    int? barberId,
    String dateStr,
  ) {
    if (barberId == null) return [];
    final prefix = '$dateStr ';
    final slots = <String>{};

    for (final item in appointments) {
      if (widget.existingAppointment?.id != null &&
          item.id == widget.existingAppointment!.id) {
        continue;
      }
      final sameBarber = item.barbeiroId == barberId;
      final status = (item.status ?? '').trim().toLowerCase();
      final isActive = status != 'cancelado';
      final dt = (item.dataHora ?? '').trim();

      if (sameBarber && isActive && dt.startsWith(prefix)) {
        final timePart = dt.substring(prefix.length).trim();
        if (timePart.isNotEmpty) {
          slots.add(timePart);
        }
      }
    }

    final sorted = slots.toList()..sort();
    return sorted;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _selectedDate.isBefore(today) ? today : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedTime = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final appointmentVM = context.read<AppointmentViewModel>();
    final barberId = _selectedBarberId ??
        (appointmentVM.barbers.isNotEmpty ? appointmentVM.barbers.first.id : null);

    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? const TimeOfDay(hour: 14, minute: 0),
    );
    if (picked == null || !mounted) return;

    final formattedDateTime = _formatDateTime(_selectedDate, picked);
    final reserved = _isDateTimeReserved(
      appointments: appointmentVM.appointments,
      barberId: barberId,
      formattedDateTime: formattedDateTime,
    );

    if (reserved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'O horário ${_formatTime(picked)} já está reservado para este barbeiro.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _selectedTime = picked;
    });
  }

  Future<void> _submit() async {
    final authVM = context.read<AuthViewModel>();
    final appointmentVM = context.read<AppointmentViewModel>();

    final barberId = _selectedBarberId ??
        (appointmentVM.barbers.isNotEmpty ? appointmentVM.barbers.first.id : null);
    final serviceId = _selectedServiceId ??
        (appointmentVM.services.isNotEmpty ? appointmentVM.services.first.id : null);

    if (barberId == null || serviceId == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione o barbeiro, o serviço, a data e o horário.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final formattedDateTime = _formatDateTime(_selectedDate, _selectedTime!);
    if (_isDateTimeReserved(
      appointments: appointmentVM.appointments,
      barberId: barberId,
      formattedDateTime: formattedDateTime,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este horário já está reservado. Escolha outro horário.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final BarberModel barber = appointmentVM.barbers.firstWhere(
      (b) => b.id == barberId,
      orElse: () => appointmentVM.barbers.first,
    );
    final ServiceModel service = appointmentVM.services.firstWhere(
      (s) => s.id == serviceId,
      orElse: () => appointmentVM.services.first,
    );

    final model = AppointmentModel(
      id: widget.existingAppointment?.id,
      usuarioId: authVM.currentUser?.id ?? 1,
      barbeiroId: barber.id,
      servicoId: service.id,
      barbeiroNome: barber.nome,
      servicoNome: service.nome,
      servicoPreco: service.preco,
      dataHora: formattedDateTime,
      status: widget.existingAppointment?.status ?? 'Agendado',
    );

    final bool ok;
    if (widget.existingAppointment?.id != null) {
      ok = await appointmentVM.editAppointment(widget.existingAppointment!.id!, model);
    } else {
      ok = await appointmentVM.addAppointment(model);
    }

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agendamento salvo e horário reservado!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appointmentVM.errorMessage ?? 'Erro ao salvar agendamento'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  InputDecoration _pillDropdownDecoration({required IconData icon}) {
    final pillBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: const BorderSide(color: Colors.white54),
    );

    return InputDecoration(
      prefixIcon: Icon(icon, color: _goldColor),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      border: pillBorder,
      enabledBorder: pillBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: const BorderSide(color: _goldColor, width: 1.5),
      ),
    );
  }

  ButtonStyle _pillOutlinedButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: _goldColor,
      iconColor: _goldColor,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      side: const BorderSide(color: Colors.white54),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appointmentVM = context.watch<AppointmentViewModel>();
    final barbers = appointmentVM.barbers;
    final services = appointmentVM.services;

    final effectiveBarberId =
        _selectedBarberId ?? (barbers.isNotEmpty ? barbers.first.id : null);
    final effectiveServiceId =
        _selectedServiceId ?? (services.isNotEmpty ? services.first.id : null);
    final dateStr = _formatDate(_selectedDate);
    final reservedTimes = _reservedTimesForSelectedBarberAndDate(
      appointmentVM.appointments,
      effectiveBarberId,
      dateStr,
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: _goldColor, width: 1.5),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo_barbearia.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              widget.existingAppointment == null
                  ? 'Barbearia Classic — Novo Agendamento'
                  : 'Barbearia Classic — Editar Agendamento',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Barbeiro', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: effectiveBarberId,
                  iconEnabledColor: _goldColor,
                  style: const TextStyle(color: _goldColor, fontSize: 15),
                  decoration: _pillDropdownDecoration(icon: Icons.content_cut),
                  items: barbers
                      .map(
                        (b) => DropdownMenuItem<int>(
                          value: b.id,
                          child: Text(b.nome),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedBarberId = value;
                      _selectedTime = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text('Serviço', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: effectiveServiceId,
                  iconEnabledColor: _goldColor,
                  style: const TextStyle(color: _goldColor, fontSize: 15),
                  decoration: _pillDropdownDecoration(icon: Icons.design_services_outlined),
                  items: services
                      .map(
                        (s) => DropdownMenuItem<int>(
                          value: s.id,
                          child: Text('${s.nome} - R\$ ${s.preco.toStringAsFixed(2)}'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedServiceId = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text('Data', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: _pillOutlinedButtonStyle(),
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text('Data selecionada: $dateStr'),
                ),
                const SizedBox(height: 16),
                const Text('Horário', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: _pillOutlinedButtonStyle(),
                  onPressed: _pickTime,
                  icon: const Icon(Icons.access_time),
                  label: Text(
                    _selectedTime == null
                        ? 'Escolher horário'
                        : 'Horário selecionado: ${_formatTime(_selectedTime!)}',
                  ),
                ),
                if (reservedTimes.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Horários já reservados nesta data para este barbeiro:',
                    style: TextStyle(color: Colors.redAccent, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: reservedTimes
                        .map(
                          (slot) => Chip(
                            label: Text('$slot • Reservado'),
                            backgroundColor: Colors.red.withValues(alpha: 0.18),
                            labelStyle: const TextStyle(color: Colors.redAccent),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: appointmentVM.isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _goldColor,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: appointmentVM.isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'CONFIRMAR RESERVA',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}