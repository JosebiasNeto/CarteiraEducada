import 'package:material_ui/material_ui.dart';

import '../../../core/app_info.dart';
import '../../../design_system/design_system.dart';

/// Sobre v2: versão, ajuda rápida (AI-first via MCP) e política de privacidade.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const List<(String, String)> _help = <(String, String)>[
    (
      'App 100% leitura, IA no comando via MCP',
      'Você conecta ChatGPT, Claude ou Gemini ao servidor MCP do Carteira Educada. '
          'A IA lê sua estrutura, entrevista você, processa extratos/faturas e '
          'grava no seu Cloud Firestore enquanto o app exibe tudo ao vivo.',
    ),
    (
      'Open Finance ou extratos',
      'Se você usa Open Finance (Cumbuca, Belvo ou UPX) conectado na sua IA, ela lê seus '
          'dados por lá. Sem Open Finance, envie faturas de cartão e extratos '
          'dos últimos meses diretamente na conversa com a IA.',
    ),
    (
      'Histórico e Undo em cascata',
      'Cada alteração feita pela IA gera um registro auditável. Em Configurações '
          '> Histórico da IA você pode desfazer qualquer ação com reversão em '
          'cascata ordenada.',
    ),
  ];

  static const List<(String, String)> _privacy = <(String, String)>[
    (
      'Seus dados isolados na sua conta',
      'Cada usuário possui sua própria conta autenticada no Firebase Auth e '
          'documentos isolados por UID no Cloud Firestore. Regras de segurança '
          'impedem alterações financeiras diretas pelo cliente.',
    ),
    (
      'Conexão segura com sua IA (OAuth 2.1)',
      'O servidor MCP utiliza OAuth 2.1 com PKCE vinculado à sua conta Firebase. '
          'O aplicativo nunca solicita nem armazena senhas de bancos.',
    ),
    (
      'PIN e biometria locais',
      'O PIN é guardado só no armazenamento seguro do aparelho. A biometria é '
          'validada pelo próprio sistema; o app não acessa sua digital nem seu rosto.',
    ),
    (
      'Publicidade e terceiros',
      'Não há anúncios, venda de dados, rastreadores nem SDKs de analytics.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre')),
      body: ListView(
        key: const Key('about-list'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          Text('Carteira Educada', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          const Text('Versão $appVersion'),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader('Ajuda rápida'),
          for (final item in _help) _block(context, item),
          const SectionHeader('Política de privacidade'),
          for (final item in _privacy) _block(context, item),
          const SizedBox(height: AppSpacing.sm),
          const Text('Versão online: $privacyPolicyUrl'),
        ],
      ),
    );
  }

  Widget _block(BuildContext context, (String, String) item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(item.$1, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(item.$2),
            ],
          ),
        ),
      ),
    );
  }
}
