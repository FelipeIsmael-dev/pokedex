import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'badges.dart';
import 'surface_card.dart';

class TrainerLimits {
  static const nicknameMax = 30;
  static const notesMax = 500;
}

class NicknameField extends StatelessWidget {
  const NicknameField({
    super.key,
    required this.controller,
    this.hint,
    this.optional = false,
  });

  final TextEditingController controller;
  final String? hint;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(
          label: 'Apelido (Nickname)',
          trailing: optional
              ? const Text('Opcional', style: TextStyle(fontSize: 12, color: AppColors.muted))
              : null,
        ),
        TextFormField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(TrainerLimits.nicknameMax)],
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: const Icon(Icons.badge_outlined, size: 20),
          ),
          validator: optional
              ? null
              : (value) => (value == null || value.trim().isEmpty) ? 'Informe um apelido.' : null,
        ),
      ],
    );
  }
}

class LevelPicker extends StatelessWidget {
  const LevelPicker({super.key, required this.level, required this.onChanged});

  final int level;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_rounded, size: 18, color: AppColors.brand),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Nível Atual do Pokémon',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              LevelBadge(level: level, large: true),
            ],
          ),
          Slider(
            value: level.toDouble(),
            min: 1,
            max: 100,
            divisions: 99,
            semanticFormatterCallback: (value) => 'Nível ${value.round()}',
            onChanged: (value) => onChanged(value.round()),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('1', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                Text('100', style: TextStyle(fontSize: 11, color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class NotesField extends StatelessWidget {
  const NotesField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(
          label: 'Observações & Estratégia de Combate',
          trailing: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => Text(
              '${value.text.length}/${TrainerLimits.notesMax}',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          minLines: 3,
          maxLines: 5,
          inputFormatters: [LengthLimitingTextInputFormatter(TrainerLimits.notesMax)],
          decoration: const InputDecoration(
            hintText: 'Natureza, EVs, itens, set de golpes...',
          ),
        ),
      ],
    );
  }
}

class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.busy = false,
    this.busyLabel = 'Salvando...',
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;
  final String busyLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: AppColors.brand.withValues(alpha: 0.28), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          onPressed: busy ? null : onPressed,
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                )
              : Icon(icon),
          label: Text(busy ? busyLabel : label),
        ),
      ),
    );
  }
}
