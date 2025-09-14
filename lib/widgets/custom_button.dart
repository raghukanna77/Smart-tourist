import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isDisabled;
  final ButtonStyle? style;
  final Widget? icon;
  final double? width;
  final double? height;
  final Color? backgroundColor;
  final Color? textColor;
  final Gradient? gradient;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isDisabled = false,
    this.style,
    this.icon,
    this.width,
    this.height,
    this.backgroundColor,
    this.textColor,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final bool disabled = isDisabled || isLoading || onPressed == null;

    Widget buttonChild = Text(
      text,
      style: TextStyle(
        color: textColor ?? Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 16,
      ),
    );

    if (isLoading) {
      buttonChild = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                textColor ?? Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Loading...',
            style: TextStyle(
              color: textColor ?? Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ],
      );
    }

    if (gradient != null) {
      return Container(
        width: width ?? double.infinity,
        height: height ?? 48,
        decoration: BoxDecoration(
          gradient: disabled ? null : gradient,
          color: disabled ? Colors.grey : backgroundColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: disabled ? null : [
            BoxShadow(
              color: (backgroundColor ?? Theme.of(context).colorScheme.primary).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Center(child: buttonChild),
          ),
        ),
      );
    }

    if (icon != null) {
      return SizedBox(
        width: width ?? double.infinity,
        height: height ?? 48,
        child: ElevatedButton.icon(
          onPressed: disabled ? null : onPressed,
          icon: isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      textColor ?? Colors.white,
                    ),
                  ),
                )
              : icon!,
          label: Text(text),
          style: style ??
              ElevatedButton.styleFrom(
                backgroundColor: backgroundColor ?? Theme.of(context).colorScheme.primary,
                foregroundColor: textColor ?? Colors.white,
                minimumSize: Size(width ?? double.infinity, height ?? 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: disabled ? 0 : 4,
              ),
        ),
      );
    }

    return SizedBox(
      width: width ?? double.infinity,
      height: height ?? 48,
      child: ElevatedButton(
        onPressed: disabled ? null : onPressed,
        style: style ??
            ElevatedButton.styleFrom(
              backgroundColor: backgroundColor ?? Theme.of(context).colorScheme.primary,
              foregroundColor: textColor ?? Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: disabled ? 0 : 4,
            ),
        child: buttonChild,
      ),
    );
  }
}
