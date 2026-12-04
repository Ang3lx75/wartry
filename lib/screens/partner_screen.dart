import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Ecrã "Os meus produtos" (só parceiros: documento `partners/{uid}`).
///
/// Por agora só mostra a área vazia; adicionar, editar e esconder peças
/// chega no passo seguinte (produtos com `ownerId`).
class PartnerScreen extends ConsumerWidget {
  const PartnerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Os meus produtos')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.storefront_outlined, size: 64, color: AppColors.bege),
              SizedBox(height: 16),
              Text(
                'Ainda não tens peças na loja.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.bege,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Em breve vais poder adicionar, editar e esconder as tuas peças aqui.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.bege),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
