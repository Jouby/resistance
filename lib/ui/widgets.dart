import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/rules.dart';
import 'theme.dart';

// ---------------------------------------------------------------------------
// The wall every screen is painted on

/// Concrete wall with faint vertical streaks, an optional coloured glow and
/// danger tape, plus the square home button and the screen's label.
class Wall extends StatelessWidget {
  const Wall({
    super.key,
    required this.child,
    this.onHome,
    this.title,
    this.glow,
    this.tape = false,
    this.scroll = true,
  });

  final Widget child;
  final VoidCallback? onHome;
  final String? title;
  final Color? glow;
  final bool tape;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      child: child,
    );
    Widget centered(Widget w) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: w,
      ),
    );
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: Palette.wall,
          gradient: glow == null
              ? null
              : RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 0.9,
                  colors: [
                    Color.alphaBlend(
                      glow!.withValues(alpha: 0.16),
                      Palette.wall,
                    ),
                    Palette.wall,
                  ],
                ),
        ),
        child: CustomPaint(
          painter: _StreakPainter(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (tape) const DangerTape(),
              Expanded(
                child: SafeArea(
                  top: !tape,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (onHome != null || title != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                          child: centered(
                            Row(
                              children: [
                                if (onHome != null)
                                  SquareIconButton(
                                    icon: Icons.home_outlined,
                                    tooltip: 'Accueil',
                                    onPressed: onHome!,
                                  )
                                else
                                  const SizedBox(width: 44),
                                Expanded(
                                  child: Text(
                                    title ?? '',
                                    textAlign: TextAlign.center,
                                    style: label(),
                                  ),
                                ),
                                const SizedBox(width: 44),
                              ],
                            ),
                          ),
                        ),
                      Expanded(
                        child: scroll
                            ? LayoutBuilder(
                                builder: (context, constraints) =>
                                    SingleChildScrollView(
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: constraints.maxHeight,
                                        ),
                                        child: IntrinsicHeight(
                                          child: centered(body),
                                        ),
                                      ),
                                    ),
                              )
                            : centered(body),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x06FFFFFF);
    for (var x = 0.0; x < size.width; x += 7) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 2, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Yellow and black hazard stripes.
class DangerTape extends StatelessWidget {
  const DangerTape({super.key, this.height = 20});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height + MediaQuery.paddingOf(context).top,
    child: CustomPaint(painter: _TapePainter()),
  );
}

class _TapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = Palette.ink);
    final yellow = Paint()..color = Palette.danger;
    const w = 14.0;
    for (var x = -size.height; x < size.width + size.height; x += 2 * w) {
      canvas.drawPath(
        Path()
          ..moveTo(x, size.height)
          ..lineTo(x + w, size.height)
          ..lineTo(x + w + size.height, 0)
          ..lineTo(x + size.height, 0)
          ..close(),
        yellow,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.transparent,
      shape: const Border.fromBorderSide(
        BorderSide(color: Palette.line, width: 2),
      ),
      child: InkWell(
        onTap: onPressed,
        child: SizedBox.square(
          dimension: 44,
          child: Icon(
            icon,
            size: 20,
            color: Palette.soft,
            semanticLabel: tooltip,
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Torn posters

/// Irregular paper edges, as fractions of the width and height.
const _tornA = [
  Offset(0, .02),
  Offset(.08, 0),
  Offset(.22, .015),
  Offset(.40, 0),
  Offset(.63, .01),
  Offset(.80, 0),
  Offset(1, .015),
  Offset(.99, .30),
  Offset(1, .62),
  Offset(.985, 1),
  Offset(.84, .985),
  Offset(.70, 1),
  Offset(.52, .975),
  Offset(.35, 1),
  Offset(.18, .98),
  Offset(0, 1),
  Offset(.015, .66),
  Offset(0, .35),
];

const _tornB = [
  Offset(0, .015),
  Offset(.12, 0),
  Offset(.30, .01),
  Offset(.55, 0),
  Offset(.78, .012),
  Offset(1, 0),
  Offset(.992, .5),
  Offset(1, 1),
  Offset(.76, .988),
  Offset(.5, 1),
  Offset(.24, .986),
  Offset(0, 1),
  Offset(.008, .5),
];

class _TornClipper extends CustomClipper<Path> {
  const _TornClipper(this.points);
  final List<Offset> points;

  @override
  Path getClip(Size size) => Path()
    ..addPolygon([
      for (final p in points) Offset(p.dx * size.width, p.dy * size.height),
    ], true);

  @override
  bool shouldReclip(covariant _TornClipper old) => old.points != points;
}

/// A sheet of poster paper, slightly askew, with torn edges.
class TornPaper extends StatelessWidget {
  const TornPaper({
    super.key,
    required this.child,
    this.angle = -1.5,
    this.color = Palette.paper,
    this.rough = false,
  });

  final Widget child;

  /// Tilt in degrees.
  final double angle;
  final Color color;

  /// Rougher edges, for big posters.
  final bool rough;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle * pi / 180,
    child: ClipPath(
      clipper: _TornClipper(rough ? _tornA : _tornB),
      child: ColoredBox(
        color: color,
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Palette.ink),
          child: child,
        ),
      ),
    ),
  );
}

/// « LE PARTI VOUS OBSERVE »: the regime's poster, an eye in a black disc
/// over a red diagonal band. Can be tagged by the Network or crossed out.
class PartyPoster extends StatelessWidget {
  const PartyPoster({
    super.key,
    this.height = 340,
    this.tagged = false,
    this.crossed = false,
    this.compact = false,
  });

  final double height;
  final bool tagged;
  final bool crossed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final disc = compact ? 112.0 : 150.0;
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: compact ? 14 : 6,
            right: compact ? 14 : 6,
            child: TornPaper(
              angle: compact ? 2 : -2.5,
              rough: true,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _BandPainter(compact: compact)),
                  ),
                  Align(
                    alignment: compact
                        ? const Alignment(0, -0.45)
                        : const Alignment(0.82, -0.62),
                    child: _EyeDisc(size: disc),
                  ),
                  if (!compact)
                    Positioned(
                      left: 18,
                      top: 22,
                      child: Text(
                        'MINISTÈRE\nDE L\'ORDRE',
                        style: anton(
                          15,
                          color: Palette.ink,
                          spacing: 2,
                          height: 1.15,
                        ),
                      ),
                    ),
                  Positioned(
                    left: 18,
                    right: 18,
                    bottom: compact ? 14 : 20,
                    child: Text(
                      compact
                          ? 'LE PARTI VOUS OBSERVE'
                          : 'LE PARTI\nVOUS OBSERVE',
                      style: anton(
                        compact ? 24 : 40,
                        color: Palette.ink,
                        height: 0.98,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (tagged)
            Positioned(
              left: -10,
              top: height * 0.29,
              child: Transform.rotate(
                angle: -9 * pi / 180,
                child: Container(
                  color: Palette.ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  child: Text('NOUS AUSSI.', style: stencil(30, spacing: 2)),
                ),
              ),
            ),
          if (crossed)
            Positioned.fill(child: CustomPaint(painter: _CrossPainter())),
        ],
      ),
    );
  }
}

class _BandPainter extends CustomPainter {
  _BandPainter({required this.compact});
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final y = size.height * (compact ? 0.52 : 0.6);
    canvas.translate(size.width / 2, y);
    canvas.rotate((compact ? -14 : -16) * pi / 180);
    final h = compact ? 80.0 : 110.0;
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: size.width * 1.4, height: h),
      Paint()..color = Palette.party,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BandPainter old) => old.compact != compact;
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Palette.network.withValues(alpha: 0.92)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    final dx = size.width * 0.17, dy = size.height * 0.12;
    canvas.drawLine(
      Offset(dx, dy),
      Offset(size.width - dx, size.height - dy),
      paint,
    );
    canvas.drawLine(
      Offset(size.width - dx, dy),
      Offset(dx, size.height - dy),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EyeDisc extends StatelessWidget {
  const _EyeDisc({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(color: Palette.ink, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: CustomPaint(
      size: Size(size * 0.7, size * 0.43),
      painter: _PosterEyePainter(),
    ),
  );
}

class _PosterEyePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final eye = Path()
      ..moveTo(0, h / 2)
      ..cubicTo(w * .15, -h * .25, w * .85, -h * .25, w, h / 2)
      ..cubicTo(w * .85, h * 1.25, w * .15, h * 1.25, 0, h / 2)
      ..close();
    canvas.drawPath(eye, Paint()..color = Palette.paper);
    final c = Offset(w / 2, h / 2);
    canvas.drawCircle(c, h * 0.275, Paint()..color = Palette.party);
    canvas.drawCircle(c, h * 0.1125, Paint()..color = Palette.ink);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Camp icons: an eye for the Party, an antenna for the Network

class RoleIcon extends StatelessWidget {
  const RoleIcon({super.key, required this.role, this.size = 24, this.color});
  final Role role;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: role == Role.infiltrator
        ? EyePainter(color ?? Palette.partyText)
        : AntennaPainter(color ?? Palette.network),
  );
}

class EyePainter extends CustomPainter {
  EyePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3 * s
      ..strokeJoin = StrokeJoin.round;
    final eye = Path()
      ..moveTo(2 * s, 12 * s)
      ..quadraticBezierTo(12 * s, -2 * s, 22 * s, 12 * s)
      ..quadraticBezierTo(12 * s, 26 * s, 2 * s, 12 * s)
      ..close();
    canvas.drawPath(eye, stroke);
    canvas.drawCircle(Offset(12 * s, 12 * s), 3.5 * s, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant EyePainter old) => old.color != color;
}

class AntennaPainter extends CustomPainter {
  AntennaPainter(this.color, {this.waves = 2});
  final Color color;
  final int waves;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round;
    final c = Offset(12 * s, 10 * s);
    canvas.drawCircle(c, 2 * s, stroke);
    canvas.drawLine(Offset(12 * s, 12 * s), Offset(12 * s, 21 * s), stroke);
    canvas.drawLine(Offset(8 * s, 21 * s), Offset(16 * s, 21 * s), stroke);
    for (var i = 1; i <= waves; i++) {
      final r = (2.5 + 4 * i) * s;
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawArc(rect, pi * 0.72, pi * 0.56, false, stroke);
      canvas.drawArc(rect, -pi * 0.28, pi * 0.56, false, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant AntennaPainter old) => old.color != color;
}

// ---------------------------------------------------------------------------
// Buttons

/// Cream block, black Anton label, red arrow: the main action of a screen.
class PosterButton extends StatelessWidget {
  const PosterButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward,
    this.iconColor = Palette.party,
    this.height = 60,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final Color iconColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? Palette.paper : Palette.line,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: anton(
                        22,
                        color: enabled ? Palette.ink : Palette.muted,
                        spacing: 2,
                      ),
                    ),
                  ),
                  Icon(
                    icon,
                    size: 26,
                    color: enabled ? iconColor : Palette.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cream outline with a stencil label: secondary actions.
class StencilButton extends StatelessWidget {
  const StencilButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = Palette.paper,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: Colors.transparent,
      shape: Border.fromBorderSide(BorderSide(color: color, width: 2)),
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(label, style: stencil(18, color: color, spacing: 2)),
            ),
          ),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Game status

/// The five operations as squares: done (khaki outline + tick), sabotaged
/// (solid red + cross), current (cream paper, tilted), to come (grey outline).
class ScoreTrack extends StatelessWidget {
  const ScoreTrack({super.key, required this.game, this.height = 58});
  final GameState game;
  final double height;

  @override
  Widget build(BuildContext context) {
    final players = game.players.length;
    final over = game.phase is OverPhase;
    return Row(
      children: [
        for (var m = 0; m < missionCount; m++) ...[
          if (m > 0) const SizedBox(width: 6),
          Expanded(
            child: _Slot(
              height: height,
              size: teamSize(players, m),
              doubleFail: sabotagesNeeded(players, m) > 1,
              result: m < game.results.length ? game.results[m].success : null,
              current: !over && m == game.mission,
            ),
          ),
        ],
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.height,
    required this.size,
    required this.doubleFail,
    required this.result,
    required this.current,
  });

  final double height;
  final int size;
  final bool doubleFail;
  final bool? result;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final small = height < 48;
    final iconSize = small ? 16.0 : 24.0;
    final Widget box = switch (result) {
      true => Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Palette.ink,
          border: Border.all(color: Palette.network, width: 2),
        ),
        child: Icon(
          Icons.check,
          color: Palette.network,
          size: iconSize,
          semanticLabel: 'réussie',
        ),
      ),
      false => Container(
        height: height,
        width: double.infinity,
        color: Palette.party,
        child: Icon(
          Icons.close,
          color: Palette.ink,
          size: iconSize,
          semanticLabel: 'sabotée',
        ),
      ),
      null when current => Transform.rotate(
        angle: -3 * pi / 180,
        child: Container(
          height: height,
          width: double.infinity,
          color: Palette.paper,
          alignment: Alignment.center,
          child: Text(
            '$size',
            style: anton(small ? 18 : 30, color: Palette.ink),
          ),
        ),
      ),
      null => Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(color: Palette.line, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(
          '$size',
          style: anton(
            small ? 16 : 24,
            color: small ? Palette.dim : Palette.soft,
          ),
        ),
      ),
    };
    return Stack(
      alignment: Alignment.center,
      children: [
        box,
        if (doubleFail && result == null && !small)
          Positioned(
            top: 3,
            right: 5,
            child: Text(
              '×2',
              style: label(
                color: current ? Palette.party : Palette.danger,
                size: 10,
                spacing: 0,
              ),
            ),
          ),
      ],
    );
  }
}

const _roman = ['0', 'I', 'II', 'III', 'IIII', 'V'];

/// Rejected teams so far, counted as tally marks in yellow stencil.
class RejectionMeter extends StatelessWidget {
  const RejectionMeter({super.key, required this.count, this.showRule = false});
  final int count;
  final bool showRule;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: showRule
              ? Text(
                  '×2 : deux sabotages requis',
                  style: body(size: 12, color: Palette.muted),
                )
              : const SizedBox.shrink(),
        ),
        Text('REJETS', style: label(spacing: 1)),
        const SizedBox(width: 8),
        Text(
          _roman[count],
          style: stencil(20, color: Palette.danger, spacing: 3),
        ),
        const SizedBox(width: 4),
        Text('/ $maxRejections', style: label(color: Palette.dim, spacing: 1)),
      ],
    );
  }
}

/// Counts down and fires [onDone], so a role never stays on screen.
class AutoHideBar extends StatefulWidget {
  const AutoHideBar({super.key, required this.onDone, this.seconds = 10});
  final VoidCallback onDone;
  final int seconds;

  @override
  State<AutoHideBar> createState() => _AutoHideBarState();
}

class _AutoHideBarState extends State<AutoHideBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
          vsync: this,
          duration: Duration(seconds: widget.seconds),
        )
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) widget.onDone();
        })
        ..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => LinearProgressIndicator(
      value: 1 - _controller.value,
      minHeight: 4,
      color: Palette.danger,
      backgroundColor: Palette.line,
      borderRadius: BorderRadius.zero,
    ),
  );
}

/// Black box with a coloured 2px border.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.border = Palette.line,
    this.fill = Palette.ink,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color border;
  final Color fill;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: fill,
      border: Border.all(color: border, width: 2),
    ),
    child: child,
  );
}

/// Shown before handing the phone to someone: whose turn it is, big.
class HandOff extends StatelessWidget {
  const HandOff({
    super.key,
    required this.overline,
    required this.name,
    required this.button,
    required this.onPressed,
    this.hint,
  });

  final String overline;
  final String name;
  final String button;
  final VoidCallback onPressed;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Text(overline, style: label(color: Palette.danger)),
        const SizedBox(height: 14),
        TornPaper(
          angle: -1.5,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CONVOCATION', style: label(color: Palette.paperMuted)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    name.toUpperCase(),
                    style: anton(60, color: Palette.ink, height: 1.05),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 20),
          Text(hint!, style: body()),
        ],
        const Spacer(flex: 2),
        PosterButton(
          label: button,
          icon: Icons.visibility_outlined,
          iconColor: Palette.ink,
          onPressed: onPressed,
        ),
      ],
    );
  }
}

/// A name highlighted with a yellow marker.
class Marked extends StatelessWidget {
  const Marked(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Container(
    color: Palette.danger,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Text(
      text,
      style: (style ?? body(size: 14)).copyWith(color: Palette.ink),
    ),
  );
}
