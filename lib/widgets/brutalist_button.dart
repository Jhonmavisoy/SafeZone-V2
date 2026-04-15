import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BrutalistButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String text;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? hoverColor;
  final bool invertOnHover;

  const BrutalistButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.icon,
    this.backgroundColor,
    this.hoverColor,
    this.invertOnHover = false,
  });

  @override
  State<BrutalistButton> createState() => _BrutalistButtonState();
}

class _BrutalistButtonState extends State<BrutalistButton> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = theme.primaryColor;
    final defaultBg = widget.backgroundColor ?? theme.cardColor;
    
    final bgColor = _isHovered
        ? (widget.invertOnHover
              ? borderColor
              : (widget.hoverColor ?? AppTheme.accentYellow))
        : defaultBg;

    final textColor = _isHovered && widget.invertOnHover
        ? (isDark ? Colors.black : Colors.white)
        : (isDark ? Colors.white : Colors.black);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) {
          setState(() => _isPressed = false);
          widget.onPressed();
        },
        onTapCancel: () => setState(() => _isPressed = false),
        child: Transform.translate(
          offset: _isPressed ? const Offset(2, 2) : Offset.zero,
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              border: Border.all(
                color: borderColor,
                width: AppTheme.borderWidth,
              ),
              boxShadow: _isPressed
                  ? null
                  : [
                      BoxShadow(
                        color: borderColor,
                        offset: const Offset(2, 2),
                        blurRadius: 0,
                        spreadRadius: 0,
                      ),
                    ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: textColor, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(
                  widget.text.toUpperCase(),
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: textColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
