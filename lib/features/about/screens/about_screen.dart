import 'package:material_ui/material_ui.dart';

import '../../../core/app_info.dart';
import '../../../design_system/design_system.dart';

/// Sobre: versão, ajuda rápida e política de privacidade, tudo offline.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const List<(String, String)> _help = <(String, String)>[
    (
      'Como funciona',
      'Você monta o Mês base (receitas, despesas, cartões e anuais). Todo mês '
          'nasce dele. No Mês atual, confirme ou ajuste o que aconteceu.',
    ),
    (
      'Investimentos',
      'O valor investido só muda pelo que você executa, por rendimentos e por '
          'prejuízos. A projeção usa a sobra do Mês base e uma taxa que você escolhe.',
    ),
    (
      'Backup',
      'Em Configurações, exporte um arquivo para guardar ou conversar com uma IA '
          'e importe de volta. Importar sempre cria um relatório novo.',
    ),
  ];

  static const List<(String, String)> _privacy = <(String, String)>[
    (
      'Seus dados ficam no aparelho',
      'O Carteira Educada não tem conta, não tem servidor e não coleta nenhum '
          'dado. Tudo o que você registra fica salvo só neste aparelho.',
    ),
    (
      'Internet',
      'O app funciona sem internet. Ele só se conecta quando você toca em '
          '"Atualizar Selic" (para buscar a taxa) e para receber correções do '
          'próprio app. Nenhum dado seu é enviado nessas conexões.',
    ),
    (
      'PIN e biometria',
      'O PIN é guardado só no armazenamento seguro do aparelho e nunca entra no '
          'backup. A biometria é validada pelo próprio sistema; o app não tem '
          'acesso à sua digital nem ao seu rosto.',
    ),
    (
      'Backup',
      'O arquivo de backup só é criado quando você pede, e só vai para onde '
          'você escolher compartilhar. Quem receber o arquivo vê o que está nele.',
    ),
    (
      'Publicidade e terceiros',
      'Não há anúncios, rastreadores nem análise de uso.',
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
