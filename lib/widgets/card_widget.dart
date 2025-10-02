import 'package:flutter/material.dart';
import '../models/card.dart';

class CardWidget extends StatelessWidget {
  final CardModel card;
  final bool enabled;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool faceDown;

  const CardWidget({
    super.key,
    required this.card,
    required this.enabled,
    this.onTap,
    this.isSelected = false,
    this.faceDown = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedScale(
        scale: isSelected ? 1.1 : (enabled ? 1.0 : 0.95),
        duration: const Duration(milliseconds: 150),
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: faceDown ? 180 : 0),
            duration: const Duration(milliseconds: 300),
            builder: (context, value, child) {
              return Transform(
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(value * 3.1415927 / 180),
                alignment: Alignment.center,
                child: value < 90 ? _buildFrontCard(context) : _buildBackCard(context),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFrontCard(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 45,  // Reduced from 50
      height: 68, // Reduced from 75 to maintain aspect ratio
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
        border: Border.all(
          color: isSelected
              ? theme.colorScheme.primary
              : (enabled ? Colors.grey.shade300 : Colors.grey.shade400),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${card.rank}${card.suitSymbol}',
            style: TextStyle(
              fontSize: 12,  // Reduced from 14
              fontWeight: FontWeight.bold,
              color: card.suitColor,
            ),
          ),
          Center(
            child: Text(
              card.suitSymbol,
              style: TextStyle(
                fontSize: 22,  // Reduced from 24
                color: card.suitColor,
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: Transform.rotate(
              angle: 3.14159,
              child: Text(
                '${card.rank}${card.suitSymbol}',
                style: TextStyle(
                  fontSize: 12,  // Reduced from 14
                  fontWeight: FontWeight.bold,
                  color: card.suitColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackCard(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 45,  // Reduced from 50
      height: 68, // Reduced from 75
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: theme.colorScheme.primary,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primaryContainer,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.style,
          size: 22,  // Reduced from 24
          color: theme.colorScheme.onPrimary.withOpacity(0.5),
        ),
      ),
    );
  }
}
