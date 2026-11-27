import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/cadastro_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/produtos_admin_screen.dart';
import 'screens/fornecedores_list_screen.dart';
import 'screens/carrinho_screen.dart';
import 'screens/pedidos_screen.dart';
import 'services/notificacao_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arsenal Store',
      // Chave global usada para mostrar notificações em qualquer tela.
      navigatorKey: NotificacaoService.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3E4A3D),
          brightness: Brightness.dark,
          primary: const Color(0xFF6B7A5E),
          secondary: const Color(0xFFC8A951),
        ),
        scaffoldBackgroundColor: const Color(0xFF14161A),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          filled: true,
          fillColor: const Color(0xFF1E2126),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1D22),
          foregroundColor: Colors.white,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/cadastro': (context) => const CadastroScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/perfil': (context) => const ProfileScreen(),
        '/produtos': (context) => const ProdutosAdminScreen(),
        '/fornecedores': (context) => const FornecedoresListScreen(),
        '/carrinho': (context) => const CarrinhoScreen(),
        '/pedidos': (context) => const PedidosScreen(),
      },
    );
  }
}
