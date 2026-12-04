import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';

import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/firestore_order_service.dart';
import 'services/firestore_partner_service.dart';
import 'services/firestore_product_service.dart';
import 'services/firestore_storage.dart';
import 'services/order_service.dart';
import 'services/partner_service.dart';
import 'services/payment_service.dart';
import 'services/product_service.dart';
import 'services/local_storage.dart';
import 'state/providers.dart';
import 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseOk = await _initFirebase();
  runApp(
    MyApp(
      auth: firebaseOk ? FirebaseAuthService() : LocalAuthService(),
      products: firebaseOk ? FirestoreProductService() : MockProductService(),
      orders: firebaseOk ? FirestoreOrderService() : LocalOrderService(),
      partners: firebaseOk ? FirestorePartnerService() : LocalPartnerService(),
      payments: firebaseOk ? StripePaymentService() : LocalPaymentService(),
      storage: SharedPrefsStorage(),
      // Com sessão iniciada, favoritos e carrinho vão para a conta no Firestore.
      cloudStorage: firebaseOk ? FirestoreStorage.new : null,
    ),
  );
}

/// Tenta ligar ao Firebase. Se ainda não estiver configurado
/// (falta o google-services.json), a app usa contas locais e produtos falsos.
/// Na web não há google-services.json: as chaves vêm de `firebase_options.dart`.
Future<bool> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: kIsWeb ? DefaultFirebaseOptions.web : null,
    );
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

  /// Onde se guardam as encomendas. Se não for dado, ficam na memória.
  final OrderService? orders;

  /// Contas de parceiro (pedidos e aprovação). Se não for dado, na memória.
  final PartnerService? partners;

  /// Liga/desliga as contas de parceiro. Se não for dado, usa
  /// `kPartnersEnabled` (desligado por agora).
  final bool? partnersEnabled;

  /// Pagamentos online. Se não for dado, não há (só pagamento na entrega).
  final PaymentService? payments;

  /// Onde se guardam favoritos e carrinho. Se não for dado, fica na memória.
  final LocalStorage? storage;

  /// Cria o armazenamento na nuvem de uma conta. Se não for dado, tudo fica
  /// no [storage] mesmo com sessão iniciada.
  final LocalStorage Function(String uid)? cloudStorage;

  const MyApp({
    super.key,
    this.auth,
    this.products,
    this.orders,
    this.partners,
    this.partnersEnabled,
    this.payments,
    this.storage,
    this.cloudStorage,
  });

  @override
  Widget build(BuildContext context) {
    // O estado da app (carrinho, favoritos, separador) vive nos providers
    // de `state/providers.dart`; aqui só se escolhe que serviços usam.
    return ProviderScope(
      overrides: [
        if (auth != null) authServiceProvider.overrideWithValue(auth!),
        if (products != null)
          productServiceProvider.overrideWithValue(products!),
        if (orders != null) orderServiceProvider.overrideWithValue(orders!),
        if (partners != null)
          partnerServiceProvider.overrideWithValue(partners!),
        if (partnersEnabled != null)
          partnersEnabledProvider.overrideWithValue(partnersEnabled!),
        if (payments != null)
          paymentServiceProvider.overrideWithValue(payments!),
        if (storage != null) localStorageProvider.overrideWithValue(storage!),
        if (cloudStorage != null)
          cloudStorageFactoryProvider.overrideWithValue(cloudStorage),
      ],
      child: _buildApp(),
    );
  }

  Widget _buildApp() {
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
        // Mudar de ecrã: o novo entra a deslizar e a aparecer
        // (iPhone e Mac ficam com o deslizar nativo, que tem o gesto de voltar)
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
            TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
            TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          },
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
      home: const HomeScreen(),
    );
  }
}
