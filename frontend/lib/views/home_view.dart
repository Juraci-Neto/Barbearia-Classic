import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/appointment_model.dart';
import '../viewmodels/appointment_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'appointment_form_view.dart';
import 'barbers_view.dart';
import 'login_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const Color _goldColor = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final userId = context.read<AuthViewModel>().currentUser?.id ?? 1;
    await context.read<AppointmentViewModel>().loadInitialData(userId);
  }

  Future<void> _logout() async {
    await context.read<AuthViewModel>().logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginView()),
    );
  }

  Future<void> _deleteAppointment(int id) async {
    final vm = context.read<AppointmentViewModel>();
    final ok = await vm.removeAppointment(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Agendamento cancelado com sucesso!'
              : (vm.errorMessage ?? 'Erro ao cancelar agendamento'),
        ),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  Widget _buildBrandHeader(String? userName) {
    return Container(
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
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _goldColor,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  userName != null && userName.isNotEmpty
                      ? 'Olá, $userName'
                      : 'Seus Agendamentos',
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final appointmentVM = context.watch<AppointmentViewModel>();
    final appointments = appointmentVM.appointments;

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
              'Barbearia Classic',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: appointmentVM.isLoading ? null : _loadData,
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
                _buildBrandHeader(authVM.currentUser?.nome),
                const SizedBox(height: 18),
                const Text(
                  'Meus Agendamentos',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: appointmentVM.isLoading && appointments.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : appointments.isEmpty
                          ? const Center(
                              child: Text('Nenhum agendamento encontrado.'),
                            )
                          : ListView.separated(
                              itemCount: appointments.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final AppointmentModel item = appointments[index];
                                final serviceName = item.servicoNome ?? 'Serviço';
                                final barberName = item.barbeiroNome ?? 'Barbeiro';
                                final dateTime = item.dataHora ?? '';
                                final status = item.status ?? 'Agendado';
                                final price = item.servicoPreco;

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
                                              if (price != null)
                                                Text(
                                                  'Valor: R\$ ${price.toStringAsFixed(2)}',
                                                  style: const TextStyle(color: Colors.grey),
                                                ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Status: $status',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: status.toLowerCase().startsWith('conclu')
                                                      ? Colors.greenAccent
                                                      : _goldColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Editar',
                                          icon: const Icon(Icons.edit, color: _goldColor),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    AppointmentFormView(appointment: item),
                                              ),
                                            );
                                          },
                                        ),
                                        if (item.id != null)
                                          IconButton(
                                            tooltip: 'Excluir',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.redAccent,
                                            ),
                                            onPressed: () => _deleteAppointment(item.id!),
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _goldColor,
        foregroundColor: Colors.black,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AppointmentFormView()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text(
          'Novo Agendamento',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}