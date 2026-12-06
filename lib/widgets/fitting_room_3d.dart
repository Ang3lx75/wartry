import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/size_recommender.dart';
import '../theme/app_colors.dart';

// ---------------------------------------------------------------------------
// Motor 3D pequenino: volumes feitos de anéis (elipses), rodados, com luz e
// desenhados do mais longe para o mais perto. Medidas em cm; y para baixo
// (0 = topo da cabeça), z para quem está a ver.
// ---------------------------------------------------------------------------

class _V {
  final double x, y, z;
  const _V(this.x, this.y, this.z);
  static const zero = _V(0, 0, 0);
  _V operator +(_V o) => _V(x + o.x, y + o.y, z + o.z);
  _V operator -(_V o) => _V(x - o.x, y - o.y, z - o.z);
  _V operator *(double s) => _V(x * s, y * s, z * s);
  double dot(_V o) => x * o.x + y * o.y + z * o.z;
  _V cross(_V o) => _V(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  _V get unit {
    final l = math.sqrt(dot(this));
    return l == 0 ? this : this * (1 / l);
  }
}

/// Um anel horizontal (elipse) à altura [y], centrado em ([x], [z]).
class _Ring {
  final double x, y, z, rx, rz;
  const _Ring(this.y, this.rx, this.rz, {this.x = 0, this.z = 0});
}

/// Uma face (quadrilátero ou polígono) com a normal virada para fora.
class _Face {
  final List<_V> points;
  final _V normal;
  final Color color;

  /// Empurra a face para a frente na ordenação (a roupa ganha ao corpo).
  final double bias;
  const _Face(this.points, this.normal, this.color, this.bias);
}

const _segments = 20;

/// Grupos de partes, para a ordem de desenho (ver [Mannequin.paint]).
enum _Group { leg, arm, torso, head, hood }

/// Uma parte do boneco (ex.: braço esquerdo com a manga) e o seu centro.
class _Part {
  final _Group group;
  final _V center;
  final faces = <_Face>[];
  _Part(this.group, this.center);
}

class _Mesh {
  final _parts = <String, _Part>{};
  _Part? _current;

  /// Passa a acrescentar faces à parte [name] (cria-a se for nova).
  void use(String name, _Group group, _V center) =>
      _current = _parts.putIfAbsent(name, () => _Part(group, center));

  Iterable<_Part> get parts => _parts.values;
  List<_Face> get faces => _current!.faces;

  void _add(List<_V> pts, _V outward, Color color, double bias) {
    var n = (pts[1] - pts[0]).cross(pts[pts.length - 1] - pts[0]);
    if (n.dot(n) < 1e-9 && pts.length > 3) {
      n = (pts[2] - pts[1]).cross(pts[0] - pts[1]);
    }
    if (n.dot(outward) < 0) n = n * -1;
    faces.add(_Face(pts, n.unit, color, bias));
  }

  /// Tubo pelos [rings] (de cima para baixo), com tampas opcionais.
  void tube(
    List<_Ring> rings,
    Color color, {
    double bias = 0,
    bool capTop = false,
    bool capBottom = false,
  }) {
    List<_V> ringPts(_Ring r) => [
      for (var i = 0; i < _segments; i++)
        _V(
          r.x + r.rx * math.cos(2 * math.pi * i / _segments),
          r.y,
          r.z + r.rz * math.sin(2 * math.pi * i / _segments),
        ),
    ];
    final all = rings.map(ringPts).toList();
    for (var j = 0; j < rings.length - 1; j++) {
      final a = all[j], b = all[j + 1];
      final axis = _V(
        (rings[j].x + rings[j + 1].x) / 2,
        (rings[j].y + rings[j + 1].y) / 2,
        (rings[j].z + rings[j + 1].z) / 2,
      );
      for (var i = 0; i < _segments; i++) {
        final k = (i + 1) % _segments;
        final pts = [a[i], a[k], b[k], b[i]];
        final c = (a[i] + a[k] + b[k] + b[i]) * 0.25;
        _add(pts, _V(c.x - axis.x, 0, c.z - axis.z), color, bias);
      }
    }
    if (capTop) _add(all.first, const _V(0, -1, 0), color, bias);
    if (capBottom) _add(all.last, const _V(0, 1, 0), color, bias);
  }

  /// Elipsoide (cabeça, mãos, pés).
  void ellipsoid(_V c, double rx, double ry, double rz, Color color) {
    const stacks = 10;
    final rings = <_Ring>[
      for (var s = 0; s <= stacks; s++)
        _Ring(
          c.y - ry * math.cos(math.pi * s / stacks),
          math.max(rx * math.sin(math.pi * s / stacks), 0.01),
          math.max(rz * math.sin(math.pi * s / stacks), 0.01),
          x: c.x,
          z: c.z,
        ),
    ];
    final before = faces.length;
    tube(rings, color);
    // Normais de uma esfera: do centro para fora (também em cima e em baixo)
    for (var i = before; i < faces.length; i++) {
      final f = faces[i];
      final m = f.points.reduce((a, b) => a + b) * (1 / f.points.length);
      final out = _V(
        (m.x - c.x) / (rx * rx),
        (m.y - c.y) / (ry * ry),
        (m.z - c.z) / (rz * rz),
      );
      faces[i] = _Face(f.points, out.unit, f.color, f.bias);
    }
  }
}

/// Raio de uma elipse com volta [c] e profundidade = [ratio] × largura.
double _rxFor(double c, double ratio) =>
    c / (2 * math.pi * math.sqrt((1 + ratio * ratio) / 2));

/// Corpo (manequim bege) com a peça (oliva) vestida, em 3D.
class Mannequin {
  final _Mesh _mesh = _Mesh();
  final double height;

  Mannequin(TryOn fit, {bool hoodie = false}) : height = fit.height {
    final h = fit.height;
    double y(double f) => f * h;

    // ---- Corpo -----------------------------------------------------------
    final chestRx = _rxFor(fit.bodyChest, 0.7);
    final waistRx = _rxFor(fit.bodyWaist, 0.75);
    final hipC = math.max(fit.bodyWaist * 1.17, fit.bodyChest * 0.98);
    final hipRx = _rxFor(hipC, 0.75);
    final shoulderRx = chestRx * 1.22;

    final torso = [
      _Ring(y(0.178), 6, 5.5),
      _Ring(y(0.19), shoulderRx * 0.85, chestRx * 0.55),
      _Ring(y(0.205), shoulderRx, chestRx * 0.6),
      _Ring(y(0.26), chestRx, chestRx * 0.7),
      _Ring(
        y(0.33),
        (chestRx + waistRx) / 2,
        (chestRx * 0.7 + waistRx * 0.75) / 2,
      ),
      _Ring(y(0.40), waistRx, waistRx * 0.75),
      _Ring(y(0.50), hipRx, hipRx * 0.75),
      _Ring(y(0.545), hipRx * 0.93, hipRx * 0.68),
    ];
    _mesh.use("torso-body", _Group.torso, _V(0, y(0.35), 0));
    _mesh.tube(torso, AppColors.bege, capBottom: true);

    // Pescoço e cabeça
    _mesh.tube([
      _Ring(y(0.105), 5.2, 5.2),
      _Ring(y(0.185), 5.8, 5.6),
    ], AppColors.bege);
    final headR = h * 0.058;
    _mesh.use("head", _Group.head, _V(0, headR, 0));
    _mesh.ellipsoid(
      _V(0, headR + 1, 0.5),
      headR * 0.8,
      headR,
      headR * 0.92,
      AppColors.bege,
    );

    // Pernas
    final legX = hipRx * 0.5;
    final thigh = hipRx * 0.5;
    List<_Ring> leg(double s, {double extra = 0}) => [
      _Ring(y(0.52), thigh + extra, thigh * 0.95 + extra, x: s * legX),
      _Ring(
        y(0.62),
        thigh * 0.82 + extra,
        thigh * 0.82 + extra,
        x: s * legX * 0.95,
      ),
      _Ring(
        y(0.74),
        thigh * 0.6 + extra,
        thigh * 0.62 + extra,
        x: s * legX * 0.85,
      ),
      _Ring(
        y(0.82),
        thigh * 0.62 + extra,
        thigh * 0.66 + extra,
        x: s * legX * 0.82,
      ),
      _Ring(
        y(0.955),
        thigh * 0.38 + extra,
        thigh * 0.4 + extra,
        x: s * legX * 0.78,
      ),
    ];
    for (final s in const [-1.0, 1.0]) {
      _mesh.use("leg$s", _Group.leg, _V(s * legX, y(0.75), 0));
      _mesh.tube(leg(s), AppColors.bege, capBottom: true);
      _mesh.ellipsoid(
        _V(s * legX * 0.78, y(0.975), 4),
        4.2,
        2.4,
        9.5,
        AppColors.bege,
      );
    }

    // Braços (um pouco abertos)
    final armTopX = shoulderRx - 3.5;
    final armBottomX = shoulderRx + 3 + (chestRx - 18) * 0.3;
    List<_Ring> arm(double s, double fromT, double toT, double extra) {
      const steps = 5;
      return [
        for (var i = 0; i <= steps; i++)
          () {
            final t = fromT + (toT - fromT) * i / steps;
            final r = 4.6 - 1.9 * t + extra;
            return _Ring(
              y(0.205 + 0.29 * t),
              r,
              r,
              x: s * (armTopX + (armBottomX - armTopX) * t),
            );
          }(),
      ];
    }

    for (final s in const [-1.0, 1.0]) {
      _mesh.use("arm$s", _Group.arm, _V(s * armBottomX, y(0.35), 0));
      _mesh.tube(
        arm(s, 0, 1, 0),
        AppColors.bege,
        capTop: fit.isTrousers, // com mangas, a manga tapa o ombro
      );
      _mesh.ellipsoid(
        _V(s * (armBottomX + 0.3), y(0.515), 0),
        2.4,
        4.5,
        1.6,
        AppColors.bege,
      );
    }

    // ---- Peça ------------------------------------------------------------
    // Raio do corpo do tronco a uma altura qualquer (entre os anéis).
    (double, double) bodyAt(double yy) {
      for (var i = 0; i < torso.length - 1; i++) {
        final a = torso[i], b = torso[i + 1];
        if (yy >= a.y && yy <= b.y) {
          final t = (yy - a.y) / (b.y - a.y);
          return (a.rx + (b.rx - a.rx) * t, a.rz + (b.rz - a.rz) * t);
        }
      }
      final last = yy < torso.first.y ? torso.first : torso.last;
      return (last.rx, last.rz);
    }

    const gap = 0.7; // a roupa fica sempre um pouco por fora do corpo
    const bias = 2.0;

    if (fit.isTrousers) {
      final gx = _rxFor(fit.garmentWidth, 0.75);
      final loose = math.max(0.0, fit.garmentWidth - fit.bodyWaist) / 5;
      final top = [
        for (final f in const [0.40, 0.45, 0.50, 0.545])
          () {
            final (rx, rz) = bodyAt(y(f));
            final want = f == 0.40 ? gx : math.max(gx * rx / waistRx, rx);
            final rr = math.max(want, rx + gap) + (f > 0.4 ? loose * 0.5 : 0);
            return _Ring(y(f), rr, math.max(rz + gap, rr * rz / rx));
          }(),
      ];
      _mesh.use("torso-cloth", _Group.torso, _V(0, y(0.35), 0));
      _mesh.tube(top, AppColors.oliva, bias: bias, capBottom: true);
      // A bainha fica no tornozelo (as compridas amontoam-se lá)
      final hemY = math.min(y(0.53) + fit.garmentLength, y(0.958));
      for (final s in const [-1.0, 1.0]) {
        final rings = <_Ring>[];
        for (final r in leg(s, extra: gap + loose)) {
          if (r.y > hemY) break;
          rings.add(r);
        }
        final lastBody = leg(s).last;
        final hemR = math.max(thigh * 0.45, lastBody.rx) + gap + loose;
        final pool = fit.length == FitLength.long ? 1.6 : 0.0;
        rings.add(_Ring(hemY, hemR + pool, hemR + pool, x: s * legX * 0.79));
        _mesh.use("leg$s", _Group.leg, _V.zero);
        _mesh.tube(rings, AppColors.oliva, bias: bias, capBottom: true);
      }
    } else {
      final gx = _rxFor(fit.garmentWidth, 0.7);
      final hemY = y(0.18) + fit.garmentLength;
      final ys = <double>[y(0.175), y(0.19), y(0.205), y(0.26)];
      for (var yy = y(0.30); yy < hemY - 1; yy += h * 0.05) {
        ys.add(yy);
      }
      ys.add(hemY);
      final rings = <_Ring>[];
      for (final yy in ys) {
        final (rx, rz) = bodyAt(yy);
        double want;
        if (yy < y(0.185)) {
          want = 7.5; // gola
        } else if (yy < y(0.25)) {
          want = math.max(rx, gx * rx / chestRx);
        } else {
          want = gx; // a peça cai a direito a partir do peito
        }
        final rr = math.max(want, rx + gap);
        rings.add(_Ring(yy, rr, math.max(rz + gap, rr * 0.7)));
      }
      _mesh.use("torso-cloth", _Group.torso, _V(0, y(0.35), 0));
      _mesh.tube(rings, AppColors.oliva, bias: bias, capTop: true);

      // Mangas: curtas na t-shirt, compridas no hoodie
      final extra =
          gap +
          1.2 +
          (fit.width == FitWidth.loose ? 1.2 : 0) +
          (fit.width == FitWidth.tight ? -0.8 : 0);
      for (final s in const [-1.0, 1.0]) {
        _mesh.use("arm$s", _Group.arm, _V.zero);
        _mesh.tube(
          arm(s, -0.03, hoodie ? 0.97 : 0.32, extra),
          AppColors.oliva,
          bias: bias,
          capTop: true,
        );
      }
      if (hoodie) {
        // Capuz caído atrás do pescoço
        _mesh.use("hood", _Group.hood, _V(0, y(0.165), -7));
        _mesh.ellipsoid(_V(0, y(0.165), -7), 10.5, 6, 6.5, AppColors.oliva);
      }
    }
  }

  /// Desenha em [size], rodado [angle] radianos (0 = de frente) e visto de
  /// cima ([tilt] > 0) ou de baixo ([tilt] < 0).
  void paint(Canvas canvas, Size size, double angle, {double tilt = 0.12}) {
    final h = height;
    final k = size.height * 0.92 / h;
    final cx = size.width / 2;
    final top = size.height * 0.03;
    final cosA = math.cos(angle), sinA = math.sin(angle);
    final cosT = math.cos(tilt), sinT = math.sin(tilt);
    final midY = h / 2;

    _V rot(_V p) {
      final x = p.x * cosA + p.z * sinA;
      final z = -p.x * sinA + p.z * cosA;
      final yy = p.y - midY;
      return _V(x, yy * cosT + z * sinT + midY, z * cosT - yy * sinT);
    }

    _V rotN(_V n) {
      final x = n.x * cosA + n.z * sinA;
      final z = -n.x * sinA + n.z * cosA;
      return _V(x, n.y * cosT + z * sinT, z * cosT - n.y * sinT);
    }

    // Sombra no chão (só quando a câmara está acima do chão)
    final floor = rot(_V(0, h, 0));
    if (tilt > 0.02) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, top + floor.y * k),
          width: 46 * k,
          height: 46 * k * math.min(1.0, sinT * 1.6),
        ),
        Paint()..color = AppColors.oliva.withValues(alpha: 0.45),
      );
    }

    // Ordem das partes: pernas e braços de trás → capuz de trás → tronco
    // (corpo e depois roupa) → cabeça → braços da frente → capuz da frente.
    // Dentro de cada parte, face a face do mais longe para o mais perto.
    // Vista de baixo: os pés ficam mais perto e a cabeça mais longe.
    final fromBelow = tilt < -0.3;
    int layer(_Part p, double z) => switch (p.group) {
      _Group.leg => fromBelow ? 6 : 0,
      _Group.arm => z < 0 ? (fromBelow ? 1 : 0) : 4,
      _Group.hood => z < 0 ? 1 : 5,
      _Group.torso => 2,
      _Group.head => fromBelow ? 0 : 3,
    };
    final parts =
        [
          for (final (i, p) in _mesh.parts.indexed)
            () {
              final z = rot(p.center).z - rot(_V(0, p.center.y, 0)).z;
              return (layer(p, z), p.group == _Group.torso ? 0.0 : z, i, p);
            }(),
        ]..sort((a, b) {
          if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
          if (a.$2 != b.$2) return a.$2.compareTo(b.$2);
          return a.$3.compareTo(b.$3); // tronco: corpo antes da roupa
        });

    final l = const _V(-0.6, -0.5, 0.62).unit;
    final fill = Paint()..isAntiAlias = true;
    final seam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..isAntiAlias = true;
    for (final (_, _, _, part) in parts) {
      final visible = <(double, Path, Color)>[];
      for (final f in part.faces) {
        final n = rotN(f.normal);
        if (n.z <= 0.0) continue; // de costas para nós
        final pts = f.points.map(rot).toList();
        final depth = pts.fold(0.0, (s, p) => s + p.z) / pts.length + f.bias;
        final path = Path()
          ..addPolygon([
            for (final p in pts) Offset(cx + p.x * k, top + p.y * k),
          ], true);
        final shade = 0.3 + 0.7 * math.max(0.0, n.dot(l));
        final dark = Color.lerp(f.color, AppColors.ameixa, 0.8)!;
        visible.add((depth, path, Color.lerp(dark, f.color, shade)!));
      }
      visible.sort((a, b) => a.$1.compareTo(b.$1));
      for (final (_, path, color) in visible) {
        canvas.drawPath(path, fill..color = color);
        canvas.drawPath(path, seam..color = color); // tapa as frestas
      }
    }
  }
}

/// Pinta um [Mannequin] rodado [angle].
class Mannequin3DPainter extends CustomPainter {
  final Mannequin mannequin;
  final double angle;
  final double tilt;

  Mannequin3DPainter(this.mannequin, this.angle, {this.tilt = 0.12});

  @override
  void paint(Canvas canvas, Size size) =>
      mannequin.paint(canvas, size, angle, tilt: tilt);

  @override
  bool shouldRepaint(Mannequin3DPainter old) =>
      old.mannequin != mannequin || old.angle != angle || old.tilt != tilt;
}
