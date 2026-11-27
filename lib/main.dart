import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_product_service.dart';
import 'services/product_service.dart';
import 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseOk = await _initFirebase();
  runApp(MyApp(
    auth: firebaseOk ? FirebaseAuthService() : LocalAuthService(),
    products: firebaseOk ? FirestoreProductService() : MockProductService(),
  ));
}

/// Tenta ligar ao Firebase. Se ainda não estiver configurado
/// (falta o google-services.json), a app usa contas locais e produtos falsos.
Future<bool> _initFirebase() async {
  try {
    await Firebase.initializeApp();
    return true;
  } catch (e) {
    debugPrint('Firebase não configurado, a usar dados locais: $e');
    return false;
  }
}

class MyApp extends StatelessWidget {
  /// Sistema de contas. Se não for dado (ex.: nos testes), usa contas locais.
  final AuthService? auth;

  /// De onde vêm os produtos. Se não for dado, usa a lista falsa.
  final ProductService? products;

  const MyApp({super.key, this.auth, this.products});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wartry',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Fundo de todos os ecrãs: ameixa
        scaffoldBackgroundColor: AppColors.ameixa,
        // Só as tuas 3 cores, sem nada gerado
        colorScheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: AppColors.bege,
          onPrimary: AppColors.ameixa,
          secondary: AppColors.oliva,
          onSecondary: AppColors.bege,
          error: AppColors.oliva,
          onError: AppColors.bege,
          surface: AppColors.ameixa,
          onSurface: AppColors.bege,
        ),
        // Barra de cima: ameixa, com título e ícones bege
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.ameixa,
          foregroundColor: AppColors.bege,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
        ),
        // Barra de baixo: oliva, com itens bege
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: AppColors.oliva,
          surfaceTintColor: Colors.transparent,
          indicatorColor: AppColors.bege, // pílula atrás do item selecionado
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? AppColors.ameixa : AppColors.bege,
            );
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            return const TextStyle(color: AppColors.bege, fontSize: 12);
          }),
        ),
      ),
      home: HomeScreen(auth: auth, products: products),
    );
  }
}