import 'package:flutter/material.dart';

class EnhancedButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? textColor;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final bool isLoading;
  final ButtonType type;
  final double borderRadius;

  const EnhancedButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.backgroundColor,
    this.textColor,
    this.width,
    this.height,
    this.padding,
    this.isLoading = false,
    this.type = ButtonType.elevated,
    this.borderRadius = 12.0,
  });

  @override
  State<EnhancedButton> createState() => _EnhancedButtonState();
}

class _EnhancedButtonState extends State<EnhancedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.96,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: widget.width,
                height: widget.height ?? 48,
                padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: _getBackgroundColor(colorScheme),
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  border: widget.type == ButtonType.outlined
                      ? Border.all(
                          color: widget.backgroundColor ?? colorScheme.primary,
                          width: 2,
                        )
                      : null,
                  boxShadow: widget.type == ButtonType.elevated
                      ? [
                          BoxShadow(
                            color: (widget.backgroundColor ?? colorScheme.primary)
                                .withOpacity(_isHovered ? 0.3 : 0.2),
                            blurRadius: _isHovered ? 12 : 8,
                            offset: Offset(0, _isHovered ? 6 : 4),
                          ),
                        ]
                      : null,
                  gradient: widget.type == ButtonType.gradient
                      ? LinearGradient(
                          colors: [
                            widget.backgroundColor ?? colorScheme.primary,
                            (widget.backgroundColor ?? colorScheme.primary).withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.isLoading ? null : widget.onPressed,
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    child: Container(
                      alignment: Alignment.center,
                      child: widget.isLoading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  widget.textColor ?? Colors.white,
                                ),
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.icon != null) ...[
                                  Icon(
                                    widget.icon,
                                    color: _getTextColor(colorScheme),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  widget.text,
                                  style: TextStyle(
                                    color: _getTextColor(colorScheme),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Color _getBackgroundColor(ColorScheme colorScheme) {
    if (widget.type == ButtonType.text) return Colors.transparent;
    if (widget.type == ButtonType.outlined) {
      return _isHovered 
          ? (widget.backgroundColor ?? colorScheme.primary).withOpacity(0.08)
          : Colors.transparent;
    }
    
    Color baseColor = widget.backgroundColor ?? colorScheme.primary;
    if (_isHovered) {
      return Color.lerp(baseColor, Colors.white, 0.1) ?? baseColor;
    }
    return baseColor;
  }

  Color _getTextColor(ColorScheme colorScheme) {
    if (widget.textColor != null) return widget.textColor!;
    
    if (widget.type == ButtonType.outlined || widget.type == ButtonType.text) {
      return widget.backgroundColor ?? colorScheme.primary;
    }
    
    return Colors.white;
  }
}

enum ButtonType {
  elevated,
  outlined,
  text,
  gradient,
}