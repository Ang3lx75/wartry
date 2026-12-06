import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../models/size_profile.dart';
import '../services/size_recommender.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import 'fitting_room_3d.dart';
import 'size_finder_sheet.dart';

/// Se a peça tem provador (peças de vestir: letras ou calças).
bool hasFittingRoom(Product product) {
  final kind = sizeKindOf(product);
  return kind == SizeKind.letters || kind == SizeKind.trousers;
}

/// Hoodies, sweats e casacos: mangas compridas e capuz no desenho.
bool _isHoodie(Product p) {
  final text = '${p.category} ${p.name}'.toLowerCase();
  return const ['hoodie', 'sweat', 'casaco', 'camisola'].any(text.contains);
}

/// Abre o provador de [product]. Devolve o tamanho escolhido lá (ou `null`).
Future<String?> openFittingRoom(
  BuildContext context,
  Product product, {
  String? initialSize,
}) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (_) =>
          FittingRoomScreen(product: product, initialSize: initialSize),
    ),
  );
}

/// Provador: o corpo do cliente (pelas medidas) com a peça vestida, e os
/// tamanhos para trocar e ver se fica apertada, bem ou larga.
class FittingRoomScreen extends ConsumerStatefulWidget {
  final Product product;
  final String? initialSize;

  const FittingRoomScreen({super.key, required this.product, this.initialSize});

  @override
  ConsumerState<FittingRoomScreen> createState() => _FittingRoomScreenState();
}

class _FittingRoomScreenState extends ConsumerState<FittingRoomScreen> {
  String? _size;

  /// Rotação do manequim (radianos); começa um pouco de lado para se ver
  /// o volume.
  double _angle = -0.45;

  /// Inclinação: > 0 vê-se de cima, < 0 de baixo (arrastar na vertical).
  double _tilt = 0.12;

  /// O manequim só se refaz quando a peça, o tamanho ou as medidas mudam.
  Mannequin? _mannequin;
  Object? _mannequinKey;

  Widget _buildFigure(TryOn fit, bool hoodie) {
    final key = (
      fit.size,
      fit.height,
      fit.bodyChest,
      fit.bodyWaist,
      fit.kind,
      hoodie,
    );
    if (key != _mannequinKey) {
      _mannequin = Mannequin(fit, hoodie: hoodie);
      _mannequinKey = key;
    }
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (d) => setState(() {
              _angle -= d.delta.dx * 0.012;
              // Quase de cima a quase de baixo (sem virar ao contrário)
              _tilt = (_tilt + d.delta.dy * 0.01).clamp(-1.4, 1.4);
            }),
            child: CustomPaint(
              key: const ValueKey('fitting-room-figure'),
              painter: Mannequin3DPainter(_mannequin!, _angle, tilt: _tilt),
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.threesixty, size: 18, color: AppColors.bege),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Arrasta para rodar em todas as direções',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.bege),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _editMeasures() async {
    final size = await showSizeFinder(context, widget.product);
    if (size != null && mounted) setState(() => _size = size);
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final profile = ref.watch(sizeProfileProvider).value ?? const SizeProfile();
    final missing = missingMeasureFor(product, profile);

    return Scaffold(
      backgroundColor: AppColors.ameixa,
      appBar: AppBar(
        backgroundColor: AppColors.ameixa,
        foregroundColor: AppColors.bege,
        title: const Text('Provador'),
      ),
      body: SafeArea(
        child: missing != null
            ? _buildAskMeasures()
            : _buildRoom(product, profile),
      ),
    );
  }

  Widget _buildAskMeasures() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.accessibility_new,
              size: 64,
              color: AppColors.bege,
            ),
            const SizedBox(height: 16),
            const Text(
              'Para te vestirmos a peça, precisamos das tuas medidas.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppColors.bege),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.oliva,
                foregroundColor: AppColors.bege,
              ),
              icon: const Icon(Icons.straighten),
              label: const Text('Pôr as minhas medidas'),
              onPressed: _editMeasures,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoom(Product product, SizeProfile profile) {
    final recommended = recommendSize(product, profile)?.size;
    final size =
        _size ?? widget.initialSize ?? recommended ?? product.sizes.first;
    final result = tryOn(product, size, profile);

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: result == null
                ? const SizedBox.shrink()
                : _buildFigure(result, _isHoodie(product)),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          decoration: const BoxDecoration(
            color: AppColors.bege,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: const TextStyle(fontSize: 14, color: AppColors.oliva),
              ),
              const SizedBox(height: 4),
              Text(
                result == null
                    ? 'Tamanho $size'
                    : 'Tamanho $size: ${result.summary}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ameixa,
                ),
              ),
              if (recommended != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Recomendado para ti: $recommended',
                  style: const TextStyle(color: AppColors.oliva),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in product.sizes)
                    ChoiceChip(
                      label: Text(s),
                      selected: s == size,
                      backgroundColor: AppColors.bege,
                      selectedColor: AppColors.ameixa,
                      showCheckmark: false,
                      side: const BorderSide(color: AppColors.ameixa),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: s == size ? AppColors.bege : AppColors.ameixa,
                      ),
                      onSelected: (_) => setState(() => _size = s),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Peça de exemplo: medidas habituais do tamanho, '
                'não as desta peça em concreto.',
                style: TextStyle(fontSize: 12, color: AppColors.oliva),
              ),
              const SizedBox(height: 8),
              // Wrap: em ecrãs estreitos os botões ficam um por linha
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.ameixa,
                      ),
                      onPressed: _editMeasures,
                      child: const Text('Mudar medidas'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ameixa,
                        foregroundColor: AppColors.bege,
                      ),
                      onPressed: () => Navigator.of(context).pop(size),
                      child: Text('Escolher $size'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
