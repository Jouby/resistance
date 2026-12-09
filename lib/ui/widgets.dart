import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';
import '../game/rules.dart';
import 'theme.dart';

/// Night background with a faint signal grid, shared by every screen.
class Backdrop extends StatelessWidget {
  const Backdrop({
    super.key,
    required this.child,
    this.onHome,
    this.title,
    this.scroll = true,
  });

  final Widget child;
  final VoidCallback? onHome;
  final String? title;
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: child,
    );
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -1.1),
            radius: 1.4,
            colors: [Color(0xFF1C2333), Palette.night],
          ),
        ),
        child: CustomPaint(
          painter: _GridPainter(),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (onHome != null || title != null)
                  SizedBox(
                    height: 52,
                    child: Row(
                      children: [
                        if (onHome != null)
                          IconButton(
                            tooltip: 'Accueil',
                            onPressed: onHome,
                            icon: const Icon(
                              Icons.home_outlined,
                              color: Palette.muted,
                            ),
                          )
                        else
                          const SizedBox(width: 48),
                        Expanded(
                          child: Text(
                            title ?? '',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Palette.muted,
                                  letterSpacing: 3,
                                ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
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
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 520,
                                      ),
                                      child: body,
                                    ),
                                  ),
                                ),
                              ),
                        )
                      : Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: body,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Palette.line.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    const step = 32.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The app's mark: a watching eye inside a broken radar ring.
class Emblem extends StatelessWidget {
  const Emblem({super.key, this.size = 140});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _EmblemPainter());
}

class _EmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.06
      ..strokeCap = StrokeCap.round;

    ring.color = Palette.agent;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.9),
      -pi * 0.95,
      pi * 1.2,
      false,
      ring,
    );
    ring.color = Palette.infiltrator;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.9),
      pi * 0.35,
      pi * 0.5,
      false,
      ring,
    );
    ring
      ..color = Palette.line
      ..strokeWidth = r * 0.025;
    canvas.drawCircle(c, r * 0.72, ring);

    final eye = Path()
      ..moveTo(c.dx - r * 0.55, c.dy)
      ..quadraticBezierTo(c.dx, c.dy - r * 0.5, c.dx + r * 0.55, c.dy)
      ..quadraticBezierTo(c.dx, c.dy + r * 0.5, c.dx - r * 0.55, c.dy)
      ..close();
    canvas.drawPath(eye, Paint()..color = Palette.surfaceHigh);
    canvas.drawPath(
      eye,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..color = Palette.text,
    );
    canvas.drawCircle(c, r * 0.18, Paint()..color = Palette.signal);
    canvas.drawCircle(c, r * 0.07, Paint()..color = Palette.night);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Role art: a network of linked nodes for agents, a split mask for infiltrators.
class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.role, this.size = 150});
  final Role role;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _RolePainter(role));
}

class _RolePainter extends CustomPainter {
  _RolePainter(this.role);
  final Role role;

  Path _hexagon(Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = pi / 6 + i * pi / 3;
      final p = c + Offset(cos(a), sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final color = Palette.of(role);
    final hex = _hexagon(c, r * 0.95);
    canvas.drawPath(hex, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawPath(
      hex,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..color = color,
    );

    if (role == Role.agent) {
      final nodes = [
        c + Offset(0, -r * 0.45),
        c + Offset(-r * 0.42, r * 0.3),
        c + Offset(r * 0.42, r * 0.3),
        c,
      ];
      final link = Paint()
        ..color = color
        ..strokeWidth = r * 0.05
        ..strokeCap = StrokeCap.round;
      for (final n in nodes.take(3)) {
        canvas.drawLine(nodes[3], n, link);
      }
      canvas.drawLine(
        nodes[0],
        nodes[1],
        link..color = color.withValues(alpha: 0.4),
      );
      canvas.drawLine(nodes[1], nodes[2], link);
      canvas.drawLine(nodes[2], nodes[0], link);
      for (final n in nodes) {
        canvas.drawCircle(n, r * 0.13, Paint()..color = Palette.night);
        canvas.drawCircle(
          n,
          r * 0.13,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.05
            ..color = color,
        );
      }
      canvas.drawCircle(nodes[3], r * 0.06, Paint()..color = Palette.signal);
    } else {
      final mask = Path()
        ..moveTo(c.dx - r * 0.6, c.dy - r * 0.18)
        ..quadraticBezierTo(
          c.dx,
          c.dy - r * 0.42,
          c.dx + r * 0.6,
          c.dy - r * 0.18,
        )
        ..quadraticBezierTo(
          c.dx + r * 0.55,
          c.dy + r * 0.3,
          c.dx + r * 0.12,
          c.dy + r * 0.25,
        )
        ..lineTo(c.dx, c.dy + r * 0.08)
        ..lineTo(c.dx - r * 0.12, c.dy + r * 0.25)
        ..quadraticBezierTo(
          c.dx - r * 0.55,
          c.dy + r * 0.3,
          c.dx - r * 0.6,
          c.dy - r * 0.18,
        )
        ..close();
      canvas.drawPath(mask, Paint()..color = color);
      final slit = Paint()..color = Palette.night;
      for (final dx in [-r * 0.28, r * 0.28]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: c + Offset(dx, -r * 0.05),
            width: r * 0.32,
            height: r * 0.12,
          ),
          slit,
        );
      }
      final scar = Paint()
        ..color = Palette.night
        ..strokeWidth = r * 0.04;
      canvas.drawLine(c + Offset(0, -r * 0.34), c + Offset(0, r * 0.06), scar);
    }
  }

  @override
  bool shouldRepaint(covariant _RolePainter old) => old.role != role;
}

/// Five operation slots: team size inside, colour once played.
class ScoreTrack extends StatelessWidget {
  const ScoreTrack({super.key, required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) {
    final players = game.players.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (var m = 0; m < missionCount; m++)
          _Slot(
            size: teamSize(players, m),
            doubleFail: sabotagesNeeded(players, m) > 1,
            result: m < game.results.length ? game.results[m].success : null,
            current: m == game.mission && game.phase is! OverPhase,
          ),
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.size,
    required this.doubleFail,
    required this.result,
    required this.current,
  });

  final int size;
  final bool doubleFail;
  final bool? result;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final color = switch (result) {
      true => Palette.agent,
      false => Palette.infiltrator,
      null => Palette.surfaceHigh,
    };
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: current ? Palette.signal : Palette.line,
              width: current ? 3 : 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: result == null
              ? Text(
                  '$size',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                )
              : Icon(
                  result! ? Icons.check_rounded : Icons.close_rounded,
                  color: Palette.night,
                  size: 30,
                ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 14,
          child: doubleFail
              ? const Text(
                  '2 sabotages',
                  style: TextStyle(
                    fontSize: 9,
                    color: Palette.signal,
                    letterSpacing: .3,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

/// Rejected teams in a row, out of five.
class RejectionMeter extends StatelessWidget {
  const RejectionMeter({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Rejets',
          style: TextStyle(color: Palette.muted, fontSize: 13),
        ),
        const SizedBox(width: 10),
        for (var i = 0; i < maxRejections; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < count
                  ? (i == maxRejections - 1
                        ? Palette.infiltrator
                        : Palette.signal)
                  : Colors.transparent,
              border: Border.all(
                color: i == maxRejections - 1
                    ? Palette.infiltrator
                    : Palette.line,
                width: 1.5,
              ),
            ),
          ),
      ],
    );
  }
}

/// Counts down and fires [onDone], so a role never stays on screen.
class AutoHideBar extends StatefulWidget {
  const AutoHideBar({super.key, required this.onDone, this.seconds = 8});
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
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: 1 - _controller.value,
          minHeight: 6,
          color: Palette.signal,
          backgroundColor: Palette.surfaceHigh,
        ),
      ),
    );
  }
}

/// Dark card used for panels.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.color, this.padding});
  final Widget child;
  final Color? color;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.surface.withValues(alpha: 0.92),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: color ?? Palette.line, width: 1.5),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding ?? const EdgeInsets.all(18), child: child),
  );
}

/// Big call to action shown before handing the phone to someone.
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
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          Icons.phonelink_lock_rounded,
          size: 56,
          color: Palette.signal,
        ),
        const SizedBox(height: 24),
        Text(
          overline,
          textAlign: TextAlign.center,
          style: text.titleMedium?.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 8),
        Text(name, textAlign: TextAlign.center, style: text.displaySmall),
        if (hint != null) ...[
          const SizedBox(height: 16),
          Text(
            hint!,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: Palette.muted),
          ),
        ],
        const SizedBox(height: 40),
        FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.visibility_outlined),
          label: Text(button),
        ),
      ],
    );
  }
}
