import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../models/size_profile.dart';
import '../services/size_recommender.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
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
                : CustomPaint(
                    key: const ValueKey('fitting-room-figure'),
                    size: Size.infinite,
                    painter: FittingRoomPainter(
                      result,
                      hoodie: _isHoodie(product),
                    ),
                  ),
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

/// Desenha o corpo (bege, transparente) e a peça (oliva) por cima.
/// Tudo é calculado em cm e depois escalado para caber no espaço.
class FittingRoomPainter extends CustomPainter {
  final TryOn fit;
  final bool hoodie;

  FittingRoomPainter(this.fit, {this.hoodie = false});

  @override
  void paint(Canvas canvas, Size size) {
    final h = fit.height;
    // cm → píxeis: o corpo ocupa 94% da altura disponível
    final k = size.height * 0.94 / h;
    final cx = size.width / 2;
    final top = size.height * 0.03;
    Offset p(double xCm, double yFrac) =>
        Offset(cx + xCm * k, top + yFrac * h * k);
    Offset pc(double xCm, double yCm) => Offset(cx + xCm * k, top + yCm * k);

    // Larguras de frente ≈ volta / 3
    final chestHalf = fit.bodyChest / 6;
    final waistHalf = fit.bodyWaist / 6;
    final shoulderHalf = chestHalf * 1.35;
    final hipHalf = math.max(waistHalf * 1.15, chestHalf * 0.95);

    final body = Paint()..color = AppColors.bege.withValues(alpha: 0.35);
    final limb = Paint()
      ..color = body.color
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Chão
    canvas.drawLine(
      p(-hipHalf * 2.2, 1.0),
      p(hipHalf * 2.2, 1.0),
      Paint()
        ..color = AppColors.bege.withValues(alpha: 0.5)
        ..strokeWidth = 2,
    );

    // Cabeça e pescoço
    final headR = h * 0.058;
    canvas.drawCircle(pc(0, headR + 1), headR * k, body);
    canvas.drawRect(Rect.fromPoints(p(-6, 0.11), p(6, 0.185)), body);

    // Braços e pernas (traços grossos)
    final armOut = shoulderHalf + 5 + (chestHalf - 16) * 0.4;
    limb.strokeWidth = 9 * k;
    for (final s in const [-1.0, 1.0]) {
      canvas.drawLine(
        p(s * (shoulderHalf - 3), 0.195),
        p(s * armOut, 0.5),
        limb,
      );
    }
    limb.strokeWidth = hipHalf * 0.9 * k;
    for (final s in const [-1.0, 1.0]) {
      canvas.drawLine(
        p(s * hipHalf * 0.5, 0.52),
        p(s * hipHalf * 0.42, 0.98),
        limb,
      );
    }

    // Tronco
    final torso = Path()
      ..moveTo(p(-shoulderHalf + 2, 0.18).dx, p(0, 0.18).dy)
      ..lineTo(p(shoulderHalf - 2, 0.18).dx, p(0, 0.18).dy);
    for (final pt in [
      p(shoulderHalf, 0.2),
      p(chestHalf, 0.28),
      p(waistHalf, 0.40),
      p(hipHalf, 0.50),
      p(hipHalf * 0.95, 0.55),
      p(-hipHalf * 0.95, 0.55),
      p(-hipHalf, 0.50),
      p(-waistHalf, 0.40),
      p(-chestHalf, 0.28),
      p(-shoulderHalf, 0.2),
    ]) {
      torso.lineTo(pt.dx, pt.dy);
    }
    torso.close();
    canvas.drawPath(torso, body);

    final cloth = Paint()..color = AppColors.oliva;
    final line = Paint()
      ..color = AppColors.bege
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    if (fit.isTrousers) {
      _paintTrousers(canvas, p, pc, hipHalf, cloth, line, k);
    } else {
      _paintTop(canvas, p, pc, shoulderHalf, chestHalf, armOut, cloth, line, k);
    }
  }

  void _paintTop(
    Canvas canvas,
    Offset Function(double, double) p,
    Offset Function(double, double) pc,
    double shoulderHalf,
    double chestHalf,
    double armOut,
    Paint cloth,
    Paint line,
    double k,
  ) {
    final h = fit.height;
    final gw = fit.garmentWidth / 6; // meia largura da peça
    final shoulderY = 0.18 * h;
    final hemY = shoulderY + fit.garmentLength;
    final sh = math.max(shoulderHalf + 1, gw * 1.1);

    // Mangas
    final sleeve = Paint()
      ..color = cloth.color
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = (fit.width == FitWidth.loose ? 13 : 11) * k;
    final sleeveEnd = hoodie ? 0.49 : 0.29;
    for (final s in const [-1.0, 1.0]) {
      final from = p(s * (sh - 4), 0.2);
      final to = p(s * armOut, 0.5);
      final t = (sleeveEnd - 0.2) / 0.3;
      canvas.drawLine(from, Offset.lerp(from, to, t)!, sleeve);
    }

    // Capuz atrás do pescoço
    if (hoodie) {
      canvas.drawOval(
        Rect.fromCenter(
          center: pc(0, shoulderY - 2),
          width: 26 * k,
          height: 12 * k,
        ),
        cloth,
      );
    }

    // Corpo da peça
    final shirt = Path()..moveTo(pc(-sh, shoulderY).dx, pc(0, shoulderY).dy);
    for (final pt in [
      pc(-7, shoulderY - 1),
      pc(7, shoulderY - 1),
      pc(sh, shoulderY),
      pc(sh, shoulderY + 3),
      pc(gw, 0.28 * h),
      pc(gw * 0.98, hemY),
      pc(-gw * 0.98, hemY),
      pc(-gw, 0.28 * h),
      pc(-sh, shoulderY + 3),
    ]) {
      shirt.lineTo(pt.dx, pt.dy);
    }
    shirt.close();
    canvas.drawPath(shirt, cloth);

    // Gola
    canvas.drawArc(
      Rect.fromCenter(
        center: pc(0, shoulderY - 1),
        width: 14 * k,
        height: 8 * k,
      ),
      0,
      math.pi,
      false,
      line,
    );
    // Bolso do hoodie
    if (hoodie) {
      final y = hemY - 14;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromPoints(pc(-gw * 0.55, y), pc(gw * 0.55, y + 10)),
          Radius.circular(3 * k),
        ),
        line,
      );
    }
    // Apertada: rugas no peito
    if (fit.width == FitWidth.tight) {
      for (final s in const [-1.0, 1.0]) {
        for (var i = 0; i < 3; i++) {
          final y = 0.27 * h + i * 3;
          canvas.drawLine(pc(s * (gw - 1), y), pc(s * (gw - 6), y + 2), line);
        }
      }
    }
  }

  void _paintTrousers(
    Canvas canvas,
    Offset Function(double, double) p,
    Offset Function(double, double) pc,
    double hipHalf,
    Paint cloth,
    Paint line,
    double k,
  ) {
    final h = fit.height;
    final gw = fit.garmentWidth / 6;
    final gh = fit.width == FitWidth.loose
        ? math.max(gw * 1.15, hipHalf + 2)
        : gw * 1.12;
    final crotchY = 0.53 * h;
    // A bainha não passa do chão (o resto amontoa-se)
    final hemY = math.min(crotchY + fit.garmentLength, h);
    final hemOut = gh * (fit.width == FitWidth.loose ? 0.7 : 0.6);
    final hemIn = gh * 0.1;

    final pants = Path()..moveTo(pc(-gw, 0.40 * h).dx, pc(0, 0.40 * h).dy);
    for (final pt in [
      pc(-gh, 0.50 * h),
      pc(-hemOut, hemY),
      pc(-hemIn, hemY),
      pc(0, crotchY + 1),
      pc(hemIn, hemY),
      pc(hemOut, hemY),
      pc(gh, 0.50 * h),
      pc(gw, 0.40 * h),
    ]) {
      pants.lineTo(pt.dx, pt.dy);
    }
    pants.close();
    canvas.drawPath(pants, cloth);

    // Cós
    canvas.drawLine(pc(-gw, 0.40 * h + 4), pc(gw, 0.40 * h + 4), line);
    // Compridas: tecido amontoado em cima do sapato
    if (fit.length == FitLength.long) {
      for (final s in const [-1.0, 1.0]) {
        for (var i = 1; i <= 2; i++) {
          final y = hemY - i * 3;
          canvas.drawLine(pc(s * hemIn, y), pc(s * hemOut, y), line);
        }
      }
    }
    // Apertadas: rugas na anca
    if (fit.width == FitWidth.tight) {
      for (final s in const [-1.0, 1.0]) {
        for (var i = 0; i < 3; i++) {
          final y = 0.47 * h + i * 3;
          canvas.drawLine(pc(s * (gh - 1), y), pc(s * (gh - 6), y + 2), line);
        }
      }
    }
  }

  @override
  bool shouldRepaint(FittingRoomPainter old) =>
      old.fit.size != fit.size ||
      old.fit.bodyChest != fit.bodyChest ||
      old.fit.bodyWaist != fit.bodyWaist ||
      old.fit.height != fit.height ||
      old.hoodie != hoodie;
}
