import 'package:material_ui/material_ui.dart';

/// Pequenas animações reutilizáveis da Wartry.
///
/// Todas respeitam a opção "remover animações" do sistema
/// (`MediaQuery.disableAnimations`): nesse caso mostram logo o resultado.

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Encolhe ligeiramente o [child] enquanto o dedo está em cima dele,
/// como um botão a ser carregado. Não interfere com o toque em si.
class PressScale extends StatefulWidget {
  final Widget child;

  /// Tamanho enquanto carregado (1 = normal).
  final double pressedScale;

  const PressScale({super.key, required this.child, this.pressedScale = 0.95});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scale = _pressed && !_reduceMotion(context)
        ? widget.pressedScale
        : 1.0;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Dá um "salto" ao [child] sempre que [value] muda
/// (ex.: coração ao marcar favorito, contador do saco).
class PopOnChange extends StatefulWidget {
  final Object? value;
  final Widget child;

  /// Tamanho máximo do salto.
  final double maxScale;

  const PopOnChange({
    super.key,
    required this.value,
    required this.child,
    this.maxScale = 1.35,
  });

  @override
  State<PopOnChange> createState() => _PopOnChangeState();
}

class _PopOnChangeState extends State<PopOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  late Animation<double> _scale = _buildScale();

  Animation<double> _buildScale() => TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: widget.maxScale,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: widget.maxScale,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 60,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(PopOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.maxScale != widget.maxScale) _scale = _buildScale();
    if (oldWidget.value != widget.value && !_reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}

/// Faz o [child] aparecer a subir e a ganhar cor, quando é criado.
/// Com [index], os elementos de uma lista entram um a seguir ao outro.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;

  /// Quanto sobe (fração da altura do próprio widget).
  final double offset;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 0.08,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  static const _step = 50; // ms entre cada elemento
  static const _maxDelay = 300; // não espera mais do que isto
  static const _length = 320; // duração da animação de cada um

  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final delay = (widget.index * _step).clamp(0, _maxDelay);
    final total = delay + _length;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
    // A espera faz parte da própria animação (sem temporizadores).
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) {
      if (_reduceMotion(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _progress,
      child: SlideTransition(
        position: Tween(
          begin: Offset(0, widget.offset),
          end: Offset.zero,
        ).animate(_progress),
        child: widget.child,
      ),
    );
  }
}
