import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import 'chat_message_view.dart';

/// Ink card that opens Obsidia, optionally asking [question] straight away.
class AskObsidiaCard extends StatelessWidget {
  const AskObsidiaCard({super.key, this.question});

  final String? question;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ask = question?.trim() ?? '';

    return Semantics(
      button: true,
      label: ask.isEmpty ? 'Ask Obsidia' : 'Ask Obsidia about $ask',
      excludeSemantics: true,
      child: Pressable(
        onTap: () => context.push(
          ask.isEmpty ? AppRoutes.obsidia : AppRoutes.obsidiaAsk(ask),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: AppColors.inkGradient,
          ),
          child: Row(
            children: [
              const ObsidiaBadge(size: 48, onDark: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ask.isEmpty ? 'Ask Obsidia' : 'Ask Obsidia instead',
                      style: text.titleMedium?.copyWith(
                        color: AppColors.onInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ask.isEmpty
                          ? 'Your vault’s AI guardian: find things, check '
                                'password health, ask anything'
                          : '“$ask”',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.onInkMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.onInk,
                ),
                child: const Icon(
                  Icons.arrow_outward_rounded,
                  size: 18,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
