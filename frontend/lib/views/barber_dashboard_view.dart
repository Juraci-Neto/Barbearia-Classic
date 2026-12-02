import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/appointment_model.dart';
import '../viewmodels/appointment_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'barbers_view.dart';
import 'login_view.dart';

class BarberDashboardView extends StatefulWidget {
  const BarberDashboardView({super.key});

  @override
  State<BarberDashboardView> createState() => _BarberDashboardViewState();
}

class _BarberDashboardViewState extends State<BarberDashboardView> {
  static const Color _goldColor = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAppointments();
    });
  }

  Future<void> _refreshAppointments() async {
    if (!mounted) return;
    final barberId = context.read<AuthViewModel>().currentUser?.id;
    if (barberId == null) return;
    await context.read<AppointmentViewModel>().loadBarberAppointments(barberId);
  }

  Future<void> _logout() async {
    await context.read<AuthViewModel>().logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginView()),
    );
  }

  Future<void> _completeAppointment(
    AppointmentModel appointment,
    int? currentBarberId,
  ) async {
    final vm = context.read<AppointmentViewModel>();
    final ok = await vm.markAsCompleted(
      appointment,
      currentBarberId: currentBarberId,
    );
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Agendamento marcado como concluído!'
              : (vm.errorMessage ?? 'Erro ao concluir agendamento'),
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final appointmentVM = context.watch<AppointmentViewModel>();
    final user = authVM.currentUser;

    final currentBarberId = user?.id;
    final currentBarberName = (user?.nome ?? '').trim().toLowerCase();

    final appointments = appointmentVM.appointments.where((item) {
      if (currentBarberId == null) return false;
      final matchesId = item.barbeiroId == currentBarberId;
      final itemBarberName = (item.barbeiroNome ?? '').trim().toLowerCase();
      final matchesName =
          currentBarberName.isNotEmpty && itemBarberName == currentBarberName;
      return matchesId || matchesName;
    }).toList();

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
            const Text(
              'Barbearia Classic — Barbeiro',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar agenda',
            icon: const Icon(Icons.refresh),
            onPressed: appointmentVM.isLoading ? null : _refreshAppointments,
          ),
          IconButton(
            tooltip: 'Sair (Logout)',
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: _logout,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _goldColor.withValues(alpha: 0.55)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: _goldColor, width: 2),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/logo_barbearia.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Barbearia Classic',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _goldColor,
                                letterSpacing: 0.6,
                              ),
                            ),
                            Text(
                              'Olá, ${user?.nome ?? 'Barbeiro'}',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (user?.email != null && user!.email.isNotEmpty)
                              Text(
                                user.email,
                                style: const TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                            const Text(
                              'Perfil: Barbeiro',
                              style: TextStyle(color: _goldColor, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const BarbersView()),
                          );
                        },
                        icon: const Icon(Icons.people, size: 18, color: _goldColor),
                        label: const Text('Equipe', style: TextStyle(color: _goldColor)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Agendamentos',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: appointmentVM.isLoading && appointments.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : appointments.isEmpty
                          ? const Center(
                              child: Text('Nenhum agendamento encontrado para você.'),
                            )
                          : ListView.separated(
                              itemCount: appointments.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = appointments[index];
                                final serviceName = item.servicoNome ?? 'Serviço';
                                final barberName = item.barbeiroNome ?? 'Barbeiro';
                                final dateTime = item.dataHora ?? '';
                                final status = item.status ?? 'Agendado';
                                final isCompleted =
                                    status.toLowerCase() == 'concluído' ||
                                        status.toLowerCase() == 'concluido';
                                final isOwner = currentBarberId != null &&
                                    item.barbeiroId == currentBarberId;

                                return Card(
                                  color: const Color(0xFF1E1E1E),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                serviceName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Barbeiro: $barberName',
                                                style: const TextStyle(color: Colors.grey),
                                              ),
                                              if (dateTime.isNotEmpty)
                                                Text(
                                                  'Data/Hora: $dateTime',
                                                  style: const TextStyle(color: Colors.grey),
                                                ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Status: $status',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: isCompleted
                                                      ? Colors.greenAccent
                                                      : _goldColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        if (isCompleted)
                                          const Chip(
                                            label: Text('Concluído'),
                                            backgroundColor: Colors.green,
                                          )
                                        else if (isOwner)
                                          ElevatedButton.icon(
                                            onPressed: appointmentVM.isLoading
                                                ? null
                                                : () => _completeAppointment(
                                                      item,
                                                      currentBarberId,
                                                    ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _goldColor,
                                              foregroundColor: Colors.black,
                                            ),
                                            icon: const Icon(Icons.check, size: 18),
                                            label: const Text('Concluir'),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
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