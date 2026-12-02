import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/appointment_viewmodel.dart';

class BarbersView extends StatelessWidget {
  const BarbersView({super.key});

  static const Color _goldColor = Color(0xFFD4AF37);

  @override
  Widget build(BuildContext context) {
    final barbers = context.watch<AppointmentViewModel>().barbers;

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
              'Barbearia Classic — Equipe',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: barbers.isEmpty
              ? const Center(child: Text('Nenhum barbeiro disponível no momento.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: barbers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final barber = barbers[index];
                    return Card(
                      color: const Color(0xFF1E1E1E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: _goldColor.withValues(alpha: 0.4)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        leading: Container(
                          width: 48,
                          height: 48,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: _goldColor, width: 1.8),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/logo_barbearia.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        title: Text(
                          barber.nome,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          barber.especialidade,
                          style: const TextStyle(color: _goldColor),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}