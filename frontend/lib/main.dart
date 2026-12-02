import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'repositories/appointment_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/barber_repository.dart';
import 'services/api_service.dart';
import 'viewmodels/appointment_viewmodel.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/barber_viewmodel.dart';
import 'views/login_view.dart';

void main() {
  final apiService = ApiService();
  final authRepository = AuthRepository(apiService);
  final appointmentRepository = AppointmentRepository(apiService);
  final barberRepository = BarberRepository(apiService);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel(authRepository)),
        ChangeNotifierProvider(
          create: (_) => AppointmentViewModel(appointmentRepository),
        ),
        ChangeNotifierProvider(create: (_) => BarberViewModel(barberRepository)),
      ],
      child: const BarbeariaApp(),
    ),
  );
}

class BarbeariaApp extends StatelessWidget {
  const BarbeariaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Barbearia Classic',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD4AF37),
          secondary: Color(0xFFD4AF37),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1A1A),
          elevation: 0,
        ),
      ),
      home: const LoginView(),
    );
  }
}