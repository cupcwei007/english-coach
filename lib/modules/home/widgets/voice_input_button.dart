import 'package:flutter/material.dart';

class VoiceInputButton extends StatelessWidget {
  final bool isListening;
  final VoidCallback onPressed;

  const VoiceInputButton({
    super.key,
    required this.isListening,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isListening
              ? const Color(0xFFE74C3C)
              : Theme.of(context).colorScheme.primary,
          boxShadow: [
            BoxShadow(
              color: (isListening
                      ? const Color(0xFFE74C3C)
                      : Theme.of(context).colorScheme.primary)
                  .withOpacity(0.3),
              blurRadius: isListening ? 16 : 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Icon(
            isListening ? Icons.mic : Icons.mic_none_rounded,
            key: ValueKey<bool>(isListening),
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}
