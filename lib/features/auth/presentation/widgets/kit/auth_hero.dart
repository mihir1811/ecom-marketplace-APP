import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../../core/brand/gemworld_mark.dart';

import 'auth_tokens.dart';

/// Fades + lifts its child into place once, staggered by [index].
class AuthReveal extends StatelessWidget {
  const AuthReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 18,
    this.blur = false,
  });

  final Widget child;
  final int index;
  final double offset;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    if (AuthMotion.reduced(context)) return child;
    var a = child
        .animate(delay: AuthMotion.stagger(index))
        .fadeIn(duration: AuthMotion.entrance, curve: AuthMotion.ease)
        .moveY(
          begin: offset,
          end: 0,
          duration: AuthMotion.entrance,
          curve: AuthMotion.ease,
        );
    if (blur) {
      a = a.blurXY(begin: 8, end: 0, duration: AuthMotion.slow);
    }
    return a;
  }
}

/// GemWorld mark + letter-spaced "GEMWORLD" wordmark.
class AuthWordmark extends StatelessWidget {
  const AuthWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette.of(context);
    return Semantics(
      header: true,
      label: 'GemWorld',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GemWorldMark(size: 15, color: p.accent),
          const SizedBox(width: AuthSpace.s8),
          Text(
            'GEMWORLD',
            style: AuthType.eyebrow(
              p,
            ).copyWith(color: p.ink, fontSize: 12, letterSpacing: 4.4),
          ),
        ],
      ),
    );
  }
}

/// Screen hero: an eyebrow, a serif statement and one supporting line.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key, required this.eyebrow, this.title, this.subtitle});

  final String eyebrow;
  final String? title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette.of(context);

    return Column(
      children: [
        const SizedBox(height: AuthSpace.s24),
        AuthReveal(
          index: 1,
          child: Text(
            eyebrow.toUpperCase(),
            textAlign: TextAlign.center,
            style: AuthType.eyebrow(p),
          ),
        ),
        if (title != null) ...[
          const SizedBox(height: AuthSpace.s12),
          AuthReveal(
            index: 2,
            blur: true,
            child: Semantics(
              header: true,
              child: Text(
                title!,
                textAlign: TextAlign.center,
                style: AuthType.display(p),
              ),
            ),
          ),
        ],
        if (subtitle != null) ...[
          const SizedBox(height: AuthSpace.s12),
          AuthReveal(
            index: 3,
            child: DefaultTextStyle.merge(
              textAlign: TextAlign.center,
              style: AuthType.body(p),
              child: subtitle!,
            ),
          ),
        ],
      ],
    );
  }
}

/// Small uppercase label that opens a group of fields.
class AuthSectionLabel extends StatelessWidget {
  const AuthSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final p = AuthPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AuthSpace.s12),
      child: Row(
        children: [
          Text(
            text.toUpperCase(),
            style: AuthType.eyebrow(
              p,
            ).copyWith(color: p.inkMuted, letterSpacing: 2),
          ),
          const SizedBox(width: AuthSpace.s12),
          Expanded(child: Container(height: 1, color: p.hairline)),
          if (trailing != null) ...[
            const SizedBox(width: AuthSpace.s12),
            Text(trailing!, style: AuthType.caption(p)),
          ],
        ],
      ),
    );
  }
}
