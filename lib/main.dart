import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/otp_screen.dart';
import 'features/auth/registration_screen.dart';
import 'features/dashboard/dashboard_screen.dart';

void main() {
  runApp(const ProviderScope(child: DealerApp()));
}

class DealerApp extends StatelessWidget {
  const DealerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Returaj', debugShowCheckedModeBanner: false, theme: _theme(Brightness.light), darkTheme: _theme(Brightness.dark), home: const AuthGate());
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00695C), brightness: brightness),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52))),
  );
}

/// Shows the screen that matches the current sign-in step.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(authProvider.select((s) => s.step));
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: switch (step) {
        AuthStep.login => const LoginScreen(),
        AuthStep.register => const RegistrationScreen(),
        AuthStep.otp => const OtpScreen(),
        AuthStep.signedIn => const DashboardScreen(),
      },
    );
  }
}
//dealer name is rahman paint and hardware house,orders-> add status (PENDING_APPROVAL,INDELIVERY,DELIVERED,CANCELLED))