import 'package:flutter/material.dart';

import '../theme_design_system.dart';

/// Rounded gradient card with an optional ambient glow and tap feedback.
class GlowCard extends StatelessWidget {
  const GlowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.radius = radiusLarge,
    this.onTap,
    this.glow = false,
    this.gradient,
    this.borderColor = const Color(0x1A5B3B92),
    this.width,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;
  final bool glow;
  final Gradient? gradient;
  final Color borderColor;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final decoration = premiumCard(
      gradient: gradient,
      radius: radius,
      glow: glow,
      borderColor: borderColor,
    );

    final foreground = gradient == null ? textPrimary : Colors.white;
    final styledChild = DefaultTextStyle.merge(
      style: bodyMedium.copyWith(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: child,
      ),
    );

    final content = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: decoration,
      child: styledChild,
    );

    if (onTap == null) {
      return Padding(
        padding: margin ?? EdgeInsets.zero,
        child: content,
      );
    }

    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: decoration,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            splashColor: brandViolet.withValues(alpha: .12),
            highlightColor: Colors.white.withValues(alpha: .03),
            child: Padding(
              padding: padding,
              child: styledChild,
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width primary CTA with gradient fill, glow and a built-in loader.
class GradientButton extends StatefulWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.loading = false,
    this.enabled = true,
    this.height = 56,
    this.gradient = brandGradient,
    this.expand = true,
    this.fontSize = 15,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool loading;
  final bool enabled;
  final double height;
  final Gradient gradient;
  final bool expand;
  final double fontSize;

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !widget.loading && widget.onTap != null;
    return GestureDetector(
      onTapDown: active ? (_) => setState(() => _pressed = true) : null,
      onTapCancel: active ? () => setState(() => _pressed = false) : null,
      onTapUp: active
          ? (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? .975 : 1,
        duration: fastAnimation,
        curve: premiumCurve,
        child: AnimatedOpacity(
          opacity: widget.enabled ? 1 : .5,
          duration: fastAnimation,
          child: Container(
            width: widget.expand ? double.infinity : null,
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              gradient: widget.gradient,
              borderRadius: BorderRadius.circular(radiusMedium),
              boxShadow: active ? glowPurple(blur: 26, alpha: .38) : const [],
            ),
            child: Center(
              child: widget.loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, size: 19, color: Colors.white),
                          const SizedBox(width: 9),
                        ],
                        Text(
                          widget.label,
                          style: bodyLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: widget.fontSize,
                            letterSpacing: .2,
                          ),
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

/// Outlined / translucent secondary action.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 52,
    this.expand = true,
    this.accent = brandViolet,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final double height;
  final bool expand;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: expand ? double.infinity : null,
      height: height,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: accent.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(radiusMedium),
            border: Border.all(color: accent.withValues(alpha: .35)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(radiusMedium),
            onTap: onTap,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: accent),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: bodyMedium.copyWith(
                      color: textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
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

/// Gold coin chip used for balances / prices.
class CoinChip extends StatelessWidget {
  const CoinChip({
    super.key,
    required this.amount,
    this.icon = Icons.monetization_on_rounded,
    this.compact = false,
    this.gradient = goldGradient,
  });

  final String amount;
  final IconData icon;
  final bool compact;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(100),
        boxShadow: glowGold(blur: 12, alpha: .12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 15, color: textPrimary),
          const SizedBox(width: 5),
          Text(
            amount,
            style: bodySmall.copyWith(
              color: textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 11 : 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded icon tile with a tinted background (used in list rows).
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color = brandViolet,
    this.size = 46,
    this.radius = 15,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: color.withValues(alpha: .3)),
      ),
      child: Icon(icon, color: color, size: size * .46),
    );
  }
}

/// Small section heading with optional trailing action.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      gradient: brandGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      title,
                      style: heading3.copyWith(fontSize: 16.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 2),
                  child: Text(
                    subtitle!,
                    style: bodySmall.copyWith(fontSize: 11.5),
                  ),
                ),
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: brandViolet,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: bodySmall.copyWith(
                color: brandViolet,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
      ],
    );
  }
}

/// Friendly empty state on a rich gradient panel.
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_rounded,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      gradient: indigoBlueGradient,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: glassGradient,
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: heading3.copyWith(color: Colors.white, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: bodyMedium.copyWith(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: .9),
            ),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            GradientButton(
              label: actionLabel!,
              onTap: onAction,
              expand: false,
              height: 44,
              fontSize: 13,
            ),
          ],
        ],
      ),
    );
  }
}
