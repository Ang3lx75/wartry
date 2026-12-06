/// Medidas do cliente para o recomendador de tamanhos.
/// Altura e peso chegam; peito, cintura e pé tornam a recomendação mais certa.
/// Com sessão iniciada ficam guardadas na conta (`users/{uid}/profile/sizes`).
class SizeProfile {
  /// Altura em cm.
  final double? height;

  /// Peso em kg.
  final double? weight;

  /// Perímetro do peito em cm (opcional).
  final double? chest;

  /// Perímetro da cintura em cm (opcional).
  final double? waist;

  /// Comprimento do pé em cm, do calcanhar ao dedo mais comprido (sapatos).
  final double? foot;

  const SizeProfile({
    this.height,
    this.weight,
    this.chest,
    this.waist,
    this.foot,
  });

  bool get isEmpty =>
      height == null &&
      weight == null &&
      chest == null &&
      waist == null &&
      foot == null;

  factory SizeProfile.fromMap(Map<String, dynamic> data) {
    double? read(String key) {
      final v = data[key];
      return v is num ? v.toDouble() : null;
    }

    return SizeProfile(
      height: read('height'),
      weight: read('weight'),
      chest: read('chest'),
      waist: read('waist'),
      foot: read('foot'),
    );
  }

  Map<String, dynamic> toMap() => {
    if (height != null) 'height': height,
    if (weight != null) 'weight': weight,
    if (chest != null) 'chest': chest,
    if (waist != null) 'waist': waist,
    if (foot != null) 'foot': foot,
  };
}
