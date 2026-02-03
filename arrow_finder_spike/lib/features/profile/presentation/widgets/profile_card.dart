import 'package:flutter/material.dart';

import '../../domain/models/profile_color.dart';

/// Card de perfil com suporte a highlight para perfil recém-criado (D26)
///
/// Exibe:
/// - Nome do perfil
/// - Chips das cores
/// - Badge "Default" se aplicável
/// - Animação de highlight (borda pulsante por 2s)
class ProfileCard extends StatefulWidget {
  final ColorProfile profile;
  final bool isHighlighted;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ProfileCard({
    super.key,
    required this.profile,
    this.isHighlighted = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends State<ProfileCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _highlightController;
  late Animation<double> _highlightAnimation;

  @override
  void initState() {
    super.initState();
    _highlightController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _highlightAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _highlightController, curve: Curves.easeInOut),
    );

    if (widget.isHighlighted) {
      _startHighlight();
    }
  }

  @override
  void didUpdateWidget(ProfileCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHighlighted && !oldWidget.isHighlighted) {
      _startHighlight();
    }
  }

  void _startHighlight() {
    _highlightController.repeat(reverse: true);
    // Parar após 2 segundos (D26)
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _highlightController.stop();
        _highlightController.reset();
      }
    });
  }

  @override
  void dispose() {
    _highlightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: _highlightAnimation,
      builder: (context, child) {
        final highlightOpacity = widget.isHighlighted
            ? _highlightAnimation.value * 0.3
            : 0.0;

        return Card(
          elevation: widget.isHighlighted ? 4 : 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: widget.isHighlighted
                  ? theme.colorScheme.primary.withOpacity(0.5 + highlightOpacity)
                  : Colors.transparent,
              width: widget.isHighlighted ? 2 : 0,
            ),
          ),
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: Nome + Badge
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.profile.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.profile.isDefault)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Default',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Cores
                  Row(
                    children: [
                      // Color dots
                      ...widget.profile.colors.take(5).map((color) {
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: color.toColor(),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.black12,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.toColor().withOpacity(0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        );
                      }),

                      const Spacer(),

                      // Contagem de cores
                      Text(
                        '${widget.profile.colorCount} ${widget.profile.colorCount == 1 ? 'cor' : 'cores'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
