import 'package:dony/core/design/design_system.dart';
import 'package:flutter/material.dart';

/// L'autre partie : avatar (photo, sinon initiales tirées du nom), nom et
/// une ligne de détail.
class CounterpartLine extends StatelessWidget {
  const CounterpartLine({
    super.key,
    required this.name,
    this.title,
    this.avatarUrl,
    this.subtitle,
    this.trailing,
  });

  final String name;

  /// Ligne principale à la place du nom (« Pour Awa S. »).
  final String? title;
  final String? avatarUrl;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        DonyAvatar(name: name, imageUrl: avatarUrl),
        const SizedBox(width: DonySpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title ?? name, style: theme.textTheme.titleSmall),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
