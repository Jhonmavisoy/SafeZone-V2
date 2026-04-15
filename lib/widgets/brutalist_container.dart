import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BrutalistContainer extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final double borderWidth;
  final bool shadow;
  final Offset? customShadowOffset;
  final EdgeInsetsGeometry padding;

  const BrutalistContainer({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderWidth = AppTheme.borderWidth,
    this.shadow = true,
    this.customShadowOffset,
    this.padding = const EdgeInsets.all(16.0),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBgColor = backgroundColor ?? theme.cardColor;
    final borderColor = theme.primaryColor;

    return Container(
      decoration: BoxDecoration(
        color: effectiveBgColor,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: borderColor,
                  offset: customShadowOffset ?? AppTheme.shadowOffset,
                  blurRadius: 0,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
