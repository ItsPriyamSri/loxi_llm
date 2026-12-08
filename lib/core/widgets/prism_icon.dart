import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';

import '../theme/prism_relay.dart';

/// Semantic glyph names for the app. Each maps to a Lucide icon; the enum
/// keeps call sites stable while the vector art stays in one audited set.
enum PrismGlyph {
  relay(LucideIcons.cpu),
  models(LucideIcons.layers),
  chat(LucideIcons.messageCircle),
  file(LucideIcons.fileText),
  download(LucideIcons.download),
  check(LucideIcons.check),
  settings(LucideIcons.settings),
  plus(LucideIcons.plus),
  chevron(LucideIcons.chevronRight),
  more(LucideIcons.ellipsis),
  close(LucideIcons.x),
  copy(LucideIcons.copy),
  audio(LucideIcons.volume2),
  pause(LucideIcons.pause),
  play(LucideIcons.play),
  stop(LucideIcons.square),
  tools(LucideIcons.wrench),
  log(LucideIcons.scrollText),
  trash(LucideIcons.trash2),
  image(LucideIcons.image),
  book(LucideIcons.bookOpen),
  refresh(LucideIcons.rotateCw),
  warn(LucideIcons.triangleAlert),
  clock(LucideIcons.clock),
  graph(LucideIcons.chartLine),
  lock(LucideIcons.lock),
  link(LucideIcons.link),
  send(LucideIcons.arrowRight),
  spark(LucideIcons.sparkles),
  down(LucideIcons.arrowDown),
  brokenImage(LucideIcons.imageOff),
  unload(LucideIcons.eject),
  speed(LucideIcons.zap),
  filter(LucideIcons.listFilter);

  const PrismGlyph(this.icon);

  final IconData icon;
}

class PrismIcon extends StatelessWidget {
  const PrismIcon(this.glyph,
      {super.key, this.size, this.color, this.mirror = false});

  final PrismGlyph glyph;
  final double? size;
  final Color? color;
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final resolved = (color ??
            theme.color ??
            Theme.of(context).colorScheme.onSurface)
        .withValues(
            alpha: (color?.a ?? theme.color?.a ?? 1) * (theme.opacity ?? 1));
    final icon = Icon(
      glyph.icon,
      size: size ?? (theme.size ?? 24).clamp(20.0, 24.0),
      color: resolved,
    );
    if (!mirror || Directionality.of(context) != TextDirection.rtl) {
      return icon;
    }
    return Transform.scale(scaleX: -1, child: icon);
  }
}

/// The app's identity: a vivid violet squircle carrying the layers motif —
/// the same mark the welcome screen wears.
class PrismBrandMark extends StatelessWidget {
  const PrismBrandMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .30),
          gradient: PrismRelay.accentGradient,
          boxShadow: [
            BoxShadow(
              color: const Color(0x805B3BE3),
              blurRadius: size * .5,
              offset: Offset(0, size * .18),
              spreadRadius: -size * .3,
            ),
          ],
        ),
        child: SizedBox.square(
          dimension: size,
          child: Icon(
            LucideIcons.layers,
            color: Colors.white,
            size: size * .60,
          ),
        ),
      ),
    );
  }
}
