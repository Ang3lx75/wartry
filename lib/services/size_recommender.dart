import '../models/product.dart';
import '../models/size_profile.dart';

/// Tipo de tamanhos de uma peça, para saber que medidas usar.
enum SizeKind {
  /// XS, S, M, L, XL... (t-shirts, hoodies, casacos).
  letters,

  /// 36, 38, 40... (calças, pela cintura).
  trousers,

  /// 38, 39, 40... (sapatos, pelo comprimento do pé).
  shoes,

  /// "Único" ou tamanhos que não se percebem: sem recomendação.
  none,
}

/// Tamanhos com letras, do mais pequeno para o maior.
const _letters = ['XXS', 'XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL'];

/// Palavras na categoria que querem dizer "sapatos".
const _shoeWords = ['sapat', 'ténis', 'tenis', 'calçado', 'calcado', 'bota'];

/// Que tipo de tamanhos tem [product].
SizeKind sizeKindOf(Product product) {
  final sizes = product.sizes.map((s) => s.trim().toUpperCase()).toList();
  if (sizes.isEmpty) return SizeKind.none;
  if (sizes.every(_letters.contains)) return SizeKind.letters;
  if (sizes.every((s) => int.tryParse(s) != null)) {
    final category = product.category.toLowerCase();
    return _shoeWords.any(category.contains)
        ? SizeKind.shoes
        : SizeKind.trousers;
  }
  return SizeKind.none;
}

/// Resultado do recomendador.
class SizeRecommendation {
  /// Tamanho a escolher (um dos tamanhos da peça).
  final String size;

  /// Em que medidas se baseou, ex.: "pelo peito (96 cm)".
  final String basis;

  /// Aviso extra, ex.: quando o tamanho ideal não existe nesta peça.
  final String? note;

  const SizeRecommendation({
    required this.size,
    required this.basis,
    this.note,
  });
}

/// Recomenda um tamanho de [product] para as medidas [m].
/// `null` quando a peça não tem tamanhos (ex.: "Único") ou faltam medidas
/// (ver [missingMeasureFor]).
SizeRecommendation? recommendSize(Product product, SizeProfile m) {
  switch (sizeKindOf(product)) {
    case SizeKind.letters:
      final ideal = _idealLetter(m);
      if (ideal == null) return null;
      return _pick(
        product.sizes,
        idealIndex: ideal.$1,
        indexOf: (s) => _letters.indexOf(s.trim().toUpperCase()).toDouble(),
        idealLabel: _letters[ideal.$1.round()],
        basis: ideal.$2,
      );
    case SizeKind.trousers:
      final ideal = _idealTrousers(m);
      if (ideal == null) return null;
      return _pick(
        product.sizes,
        idealIndex: ideal.$1.toDouble(),
        indexOf: (s) => double.parse(s.trim()),
        idealLabel: '${ideal.$1}',
        basis: ideal.$2,
      );
    case SizeKind.shoes:
      final foot = m.foot;
      if (foot == null) return null;
      // Tamanho europeu ≈ (pé + 1,5 cm de folga) × 1,5
      final ideal = ((foot + 1.5) * 1.5).round();
      return _pick(
        product.sizes,
        idealIndex: ideal.toDouble(),
        indexOf: (s) => double.parse(s.trim()),
        idealLabel: '$ideal',
        basis: 'pelo pé (${_cm(foot)})',
      );
    case SizeKind.none:
      return null;
  }
}

/// Que medida falta para recomendar um tamanho de [product], ou `null`
/// se já dá (ou se a peça não precisa).
String? missingMeasureFor(Product product, SizeProfile m) {
  switch (sizeKindOf(product)) {
    case SizeKind.letters:
      return _idealLetter(m) == null ? 'o peso (ou o peito)' : null;
    case SizeKind.trousers:
      return _idealTrousers(m) == null ? 'o peso (ou a cintura)' : null;
    case SizeKind.shoes:
      return m.foot == null ? 'o comprimento do pé' : null;
    case SizeKind.none:
      return null;
  }
}

/// Índice em [_letters] do tamanho ideal e a explicação.
(double, String)? _idealLetter(SizeProfile m) {
  final chest = m.chest;
  if (chest != null) {
    // Peito (cm): XS < 86 ≤ S < 94 ≤ M < 102 ≤ L < 110 ≤ XL < 118 ≤ XXL
    const limits = [86, 94, 102, 110, 118];
    final i = limits.where((l) => chest >= l).length + 1; // 1 = XS
    return (i.toDouble(), 'pelo peito (${_cm(chest)})');
  }
  final weight = m.weight;
  if (weight == null) return null;
  // Peso (kg): XS < 52 ≤ S < 63 ≤ M < 75 ≤ L < 87 ≤ XL < 99 ≤ XXL
  const limits = [52, 63, 75, 87, 99];
  var i = limits.where((l) => weight >= l).length + 1;
  final height = m.height;
  if (height != null) {
    if (height >= 186) i++; // muito alto: mais comprido
    if (height < 163) i--; // baixo: mais curto
  }
  i = i.clamp(1, _letters.length - 1);
  return (i.toDouble(), height != null ? 'pela altura e peso' : 'pelo peso');
}

/// Tamanho de calças ideal (36, 38, 40...) e a explicação.
(int, String)? _idealTrousers(SizeProfile m) {
  var waist = m.waist;
  var basis = waist != null ? 'pela cintura (${_cm(waist)})' : '';
  if (waist == null) {
    final weight = m.weight;
    if (weight == null) return null;
    // Estimativa da cintura a partir do peso (e da altura, se houver).
    final height = m.height ?? 175;
    waist = 42 + 0.55 * weight - 0.1 * (height - 175);
    basis = m.height != null ? 'pela altura e peso' : 'pelo peso';
  }
  // Cintura (cm): 38 ≈ 76–79, 40 ≈ 80–83, 42 ≈ 84–87... (de 4 em 4 cm)
  final size = 38 + 2 * ((waist - 76) / 4).floor();
  return (size.clamp(32, 56), basis);
}

/// Escolhe, entre os [sizes] da peça, o mais perto do ideal.
/// Em caso de empate fica o maior (é melhor largo do que apertado).
SizeRecommendation? _pick(
  List<String> sizes, {
  required double idealIndex,
  required double Function(String) indexOf,
  required String idealLabel,
  required String basis,
}) {
  String? best;
  double bestDistance = double.infinity;
  double bestIndex = -1;
  for (final s in sizes) {
    final i = indexOf(s);
    if (i < 0) continue;
    final d = (i - idealIndex).abs();
    if (d < bestDistance || (d == bestDistance && i > bestIndex)) {
      best = s;
      bestDistance = d;
      bestIndex = i;
    }
  }
  if (best == null) return null;
  return SizeRecommendation(
    size: best,
    basis: basis,
    note: bestDistance == 0
        ? null
        : 'O teu tamanho seria $idealLabel, mas esta peça não o tem.',
  );
}

/// "96 cm" ou "25,5 cm".
String _cm(double v) =>
    '${v == v.roundToDouble() ? v.round() : v.toString().replaceAll('.', ',')} cm';

// ---------------------------------------------------------------------------
// Provador: como uma peça (fictícia) de um tamanho fica no corpo
// ---------------------------------------------------------------------------

/// Largura da peça no corpo.
enum FitWidth { tight, good, loose }

/// Comprimento da peça no corpo.
enum FitLength { short, good, long }

/// Medidas (em cm) do corpo e da peça usadas pelo provador para desenhar.
class TryOn {
  final SizeKind kind;
  final String size;

  /// Altura do corpo (175 se não for conhecida).
  final double height;

  /// Peito e cintura do corpo (medidos ou estimados pelo peso).
  final double bodyChest;
  final double bodyWaist;

  /// Volta da peça: peito (parte de cima) ou cintura (calças).
  final double garmentWidth;

  /// Comprimento da peça: do ombro à bainha (cima) ou perna (calças).
  final double garmentLength;

  final FitWidth width;
  final FitLength length;

  const TryOn({
    required this.kind,
    required this.size,
    required this.height,
    required this.bodyChest,
    required this.bodyWaist,
    required this.garmentWidth,
    required this.garmentLength,
    required this.width,
    required this.length,
  });

  bool get isTrousers => kind == SizeKind.trousers;

  /// Ex.: "Fica bem · comprimento certo" ou "Apertadas · compridas".
  String get summary {
    final p = isTrousers; // calças: plural
    final w = switch (width) {
      FitWidth.tight => p ? 'Apertadas' : 'Apertada',
      FitWidth.good => p ? 'Ficam bem' : 'Fica bem',
      FitWidth.loose => p ? 'Largas' : 'Larga',
    };
    final l = switch (length) {
      FitLength.short => p ? 'curtas' : 'curta',
      FitLength.good => 'comprimento certo',
      FitLength.long => p ? 'compridas' : 'comprida',
    };
    return '$w · $l';
  }
}

/// Peito estimado pelo peso (segue os mesmos limites do recomendador:
/// 52 kg ≈ 86 cm, 75 kg ≈ 102 cm, 99 kg ≈ 118 cm).
double _estimateChest(double weight) => 50.6 + 0.68 * weight;

/// Cintura estimada pelo peso e pela altura (igual às calças).
double _estimateWaist(double weight, double height) =>
    42 + 0.55 * weight - 0.1 * (height - 175);

/// Como o tamanho [size] de [product] fica no corpo [m]. `null` se a peça
/// não é de vestir (sapatos, "Único") ou se faltam medidas.
///
/// As peças são fictícias: tamanhos com as medidas habituais do mercado,
/// iguais em todas as peças, até haver as medidas reais de cada uma.
TryOn? tryOn(Product product, String size, SizeProfile m) {
  final kind = sizeKindOf(product);
  if (kind != SizeKind.letters && kind != SizeKind.trousers) return null;
  if (missingMeasureFor(product, m) != null) return null;

  final height = m.height ?? 175;
  final weight = m.weight;
  final chest = m.chest ?? (weight == null ? null : _estimateChest(weight));
  final waist =
      m.waist ?? (weight == null ? null : _estimateWaist(weight, height));

  if (kind == SizeKind.letters) {
    final i = _letters.indexOf(size.trim().toUpperCase());
    if (i < 0 || chest == null) return null;
    // Peça: M (i = 3) tem 108 cm de peito e 67,5 cm de comprimento
    final garmentChest = 84.0 + 8 * i;
    final garmentLength = 60 + 2.5 * i;
    final ease = garmentChest - chest; // folga
    final extra = garmentLength - 0.38 * height; // vs. o ideal
    return TryOn(
      kind: kind,
      size: size,
      height: height,
      bodyChest: chest,
      bodyWaist: waist ?? chest * 0.85,
      garmentWidth: garmentChest,
      garmentLength: garmentLength,
      width: ease < 4
          ? FitWidth.tight
          : (ease > 16 ? FitWidth.loose : FitWidth.good),
      length: extra < -5
          ? FitLength.short
          : (extra > 5 ? FitLength.long : FitLength.good),
    );
  }

  final s = int.tryParse(size.trim());
  if (s == null || waist == null) return null;
  // Calças: 40 tem 82 cm de cintura e 81 cm de perna
  final garmentWaist = 78.0 + 2 * (s - 38);
  final garmentLength = 81 + 0.5 * (s - 40);
  final ease = garmentWaist - waist;
  final extra = garmentLength - 0.47 * height;
  return TryOn(
    kind: kind,
    size: size,
    height: height,
    bodyChest: chest ?? waist / 0.85,
    bodyWaist: waist,
    garmentWidth: garmentWaist,
    garmentLength: garmentLength,
    width: ease < -2
        ? FitWidth.tight
        : (ease > 2 ? FitWidth.loose : FitWidth.good),
    length: extra < -5
        ? FitLength.short
        : (extra > 5 ? FitLength.long : FitLength.good),
  );
}
