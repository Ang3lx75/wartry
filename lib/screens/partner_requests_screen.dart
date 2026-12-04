import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/partner_service.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/animations.dart';

/// Ecrã "Aprovar parceiros" (só administradores): contas que escolheram
/// "Parceiro" ao criar conta, com botões para aprovar ou recusar.
class PartnerRequestsScreen extends ConsumerStatefulWidget {
  const PartnerRequestsScreen({super.key});

  @override
  ConsumerState<PartnerRequestsScreen> createState() =>
      _PartnerRequestsScreenState();
}

class _PartnerRequestsScreenState extends ConsumerState<PartnerRequestsScreen> {
  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  /// Pedido a ser tratado agora (desativa os botões dele).
  String? _busyUid;

  Future<void> _decide(PartnerRequest request, {required bool approve}) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!approve && !await _confirmReject(request)) return;

    setState(() => _busyUid = request.uid);
    try {
      final service = ref.read(partnerServiceProvider);
      approve
          ? await service.approve(request.uid)
          : await service.reject(request.uid);
      ref.invalidate(partnerRequestsProvider);
      ref.invalidate(partnerStatusProvider); // se for o próprio admin
      _show(
        messenger,
        approve
            ? '${request.name} já é parceiro.'
            : 'Pedido de ${request.name} recusado.',
      );
    } on PartnerException catch (e) {
      _show(messenger, e.message);
    } finally {
      if (mounted) setState(() => _busyUid = null);
    }
  }

  void _show(ScaffoldMessengerState messenger, String text) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.oliva,
        content: Text(text, style: _textoClaro),
      ),
    );
  }

  Future<bool> _confirmReject(PartnerRequest request) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bege,
        title: Text(
          'Recusar o pedido de ${request.name}?',
          style: const TextStyle(color: AppColors.ameixa),
        ),
        content: const Text(
          'A conta continua a existir, mas fica só de comprador.',
          style: TextStyle(color: AppColors.ameixa),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.oliva),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ameixa,
              foregroundColor: AppColors.bege,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Recusar pedido'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(partnerRequestsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Aprovar parceiros')),
      body: requests.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.bege),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$e', textAlign: TextAlign.center, style: _textoClaro),
                const SizedBox(height: 12),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.bege),
                  onPressed: () => ref.invalidate(partnerRequestsProvider),
                  child: const Text('Tentar outra vez'),
                ),
              ],
            ),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Text(
                'Não há pedidos de parceiro por aprovar.',
                textAlign: TextAlign.center,
                style: _textoClaro,
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                FadeSlideIn(index: index, child: _buildCard(list[index])),
          );
        },
      ),
    );
  }

  Widget _buildCard(PartnerRequest request) {
    final busy = _busyUid == request.uid;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.bege, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            request.name.isEmpty ? '(sem nome)' : request.name,
            style: const TextStyle(
              color: AppColors.bege,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(request.email, style: _textoClaro),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.bege,
                    side: const BorderSide(color: AppColors.bege),
                  ),
                  onPressed: busy
                      ? null
                      : () => _decide(request, approve: false),
                  child: const Text('Recusar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.bege,
                    foregroundColor: AppColors.ameixa,
                  ),
                  onPressed: busy
                      ? null
                      : () => _decide(request, approve: true),
                  child: const Text('Aprovar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
