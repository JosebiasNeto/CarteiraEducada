import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/setup.dart';
import '../../../data/platform/ai_launcher.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/rules/ai_connect_links.dart';

/// Abre a IA escolhida com o prompt pronto, que também fica copiado.
Future<void> launchAi(
  BuildContext context, {
  required AiAppTarget target,
  required String prompt,
  required Uri uri,
}) async {
  await Clipboard.setData(ClipboardData(text: prompt));
  final opened = await getIt<AiLauncher>().openUrl(uri, target: target);
  if (!context.mounted) return;
  final message = opened
      ? 'Abrindo ${target.displayName} (prompt copiado — se não preencher, basta colar).'
      : 'Prompt copiado. Abra o ${target.displayName} e cole na conversa.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Pergunta qual IA abrir e leva o prompt pronto.
Future<void> organizeWithAi(BuildContext context, String prompt) async {
  final target = await showModalBottomSheet<AiAppTarget>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Organizar com a IA'),
          ListTile(
            key: const Key('organize-claude'),
            leading: const AppIconBadge(Icons.auto_awesome_rounded),
            title: const Text('Abrir no Claude'),
            onTap: () => Navigator.pop(sheet, AiAppTarget.claude),
          ),
          ListTile(
            key: const Key('organize-chatgpt'),
            leading: const AppIconBadge(Icons.chat_bubble_outline_rounded),
            title: const Text('Abrir no ChatGPT'),
            onTap: () => Navigator.pop(sheet, AiAppTarget.chatGpt),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    ),
  );
  if (target == null || !context.mounted) return;
  await launchAi(
    context,
    target: target,
    prompt: prompt,
    uri: switch (target) {
      AiAppTarget.claude => buildClaudeLaunchUri(prompt),
      AiAppTarget.chatGpt => buildChatGptLaunchUri(prompt),
    },
  );
}
