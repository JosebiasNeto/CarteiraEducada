/// Regras puras para links de conexão e prompts guiados do Claude e ChatGPT.
library;

const String mcpServerUrl = 'https://carteiraeducada.web.app/mcp';
const String claudeConnectorsUrl = 'https://claude.ai/settings/connectors';
const String chatGptConnectorsUrl = 'https://chatgpt.com/#settings/Connectors';

/// Portal da Belvo onde o usuário autoriza (consentimento) os próprios dados.
const String belvoPanoramaUrl = 'https://panorama.belvo.com';

/// Conector MCP da Belvo para a IA do usuário (somente leitura, uso próprio).
const String belvoMcpUrl = 'https://panorama-mcp.belvo.com/mcp';

/// Página pública com o passo a passo de conexão e importação de dados.
const String connectGuideUrl = 'https://carteiraeducada.web.app/conectar.html';

/// Passos para o usuário conectar a Belvo à própria IA.
const List<String> belvoConnectSteps = <String>[
  'Autorize seus dados no portal da Belvo e conclua o consentimento do seu banco.',
  'No Claude ou ChatGPT, adicione um conector personalizado com a URL da Belvo.',
  'Aprove o login quando pedir. O acesso é só de leitura e você revoga quando quiser.',
  'Volte aqui e toque em "Importar com a Belvo" para a IA trazer seus últimos 3 meses.',
];

/// Dicas de exportação de extratos e faturas para quem não usa Belvo.
const List<String> manualExportTips = <String>[
  'Prefira CSV ou OFX; PDF também funciona.',
  'Nubank: app > Conta > Extrato > Exportar. Fatura: Cartão > Fatura > Exportar CSV.',
  'Itaú, Bradesco, BB, Santander, Caixa: internet banking > Extrato > Salvar/Exportar (OFX ou PDF).',
  'Inter, C6, PicPay, Mercado Pago: app > Extrato > compartilhar/baixar (PDF ou CSV).',
  'Envie os últimos 3 meses de cada conta e a fatura (ou prints legíveis) de cada cartão.',
];

/// Prompt para a IA guiar a conexão da Belvo (sem depender do conector ativo).
String buildBelvoConnectPrompt() =>
    'Quero conectar a Belvo (Open Finance) na minha IA para alimentar o Carteira Educada.\n'
    'Me guie um passo por vez, até eu confirmar que deu certo:\n'
    '1. Me mande o link $belvoPanoramaUrl para eu autorizar meus dados no meu banco.\n'
    '2. Me ensine a adicionar um conector personalizado com a URL $belvoMcpUrl (Claude: $claudeConnectorsUrl; ChatGPT: $chatGptConnectorsUrl).\n'
    '3. Quando eu avisar que conectei, siga para a importação dos meus últimos 3 meses.';

/// Prompt para importar os últimos 3 meses via Belvo para o Carteira Educada.
String buildBelvoImportPrompt() =>
    'Use o conector da Belvo desta conversa para listar minhas contas e transações dos últimos 3 meses '
    'e importe no meu Carteira Educada via MCP.\n'
    'Se a Belvo não estiver conectada, chame `get_data_import_guide` no Carteira Educada e me guie.\n'
    'Separe caixa (Pix, boleto, débito, salário), pagamentos de fatura e compras de cartão. '
    'Rode `import_transactions` com `dryRun: true` só com o caixa avulso, me mostre o resumo '
    '(importadas, duplicadas, ignoradas), proponha itens fixos e metas dos cartões e só grave depois da minha confirmação.';

/// Prompt para importar extratos e faturas enviados manualmente na conversa.
String buildStatementsImportPrompt() =>
    'Vou te enviar extratos bancários dos últimos 3 meses e a fatura (ou prints) dos meus cartões. '
    'Se precisar, chame `get_data_import_guide` no Carteira Educada para me explicar como exportar.\n'
    'Separe caixa, pagamentos de fatura e compras de cartão, rode `import_transactions` com `dryRun: true` '
    'para o caixa avulso, atualize as faturas com `update_card_invoice` e só grave depois da minha confirmação, sem duplicar.';

/// Prompt enviado ao Claude para que ele guie o usuário na conexão do MCP.
String buildClaudeOnboardingPrompt() =>
    'Quero conectar meu app Carteira Educada aqui no Claude usando MCP.\n'
    'Me guie de forma resumida, objetiva e clara, um passo por vez, acompanhando até eu confirmar que deu certo:\n'
    '1. Primeiro verifique se o conector "Carteira Educada" ($mcpServerUrl) já está disponível nesta conversa.\n'
    '2. Se ainda não estiver conectado, me mande o link para cadastrar o conector ($claudeConnectorsUrl), peça para eu tocar em "Add custom connector" / "Adicionar conector personalizado", colar a URL $mcpServerUrl e concluir o login OAuth (Google ou e-mail/senha da mesma conta do app).\n'
    '3. Espere eu avisar que conectei e me ajude se aparecer qualquer erro.\n'
    '4. Assim que conectar, chame `get_onboarding_status` e leia `carteira://playbook-assistente` para começarmos a montar meu mês base, metas dos cartões e visual do app.';

/// Prompt enviado ao ChatGPT para que ele guie o usuário na conexão do MCP.
String buildChatGptOnboardingPrompt() =>
    'Quero conectar meu app Carteira Educada aqui no ChatGPT usando MCP.\n'
    'Me guie de forma resumida, objetiva e clara, um passo por vez, acompanhando até eu confirmar que deu certo:\n'
    '1. Primeiro verifique se o conector "Carteira Educada" ($mcpServerUrl) já está ativo nesta conversa.\n'
    '2. Se ainda não estiver conectado, me mande o link das configurações de conectores ($chatGptConnectorsUrl), explique rapidamente como ativar o Modo Desenvolvedor (se necessário) e criar o conector remoto MCP com a URL $mcpServerUrl e autenticação OAuth (Google ou e-mail/senha da mesma conta do app).\n'
    '3. Espere eu avisar que conectei e me ajude se aparecer qualquer erro.\n'
    '4. Assim que conectar, chame `get_onboarding_status` e leia `carteira://playbook-assistente` para começarmos a montar meu mês base, metas dos cartões e visual do app.';

/// Monta a URL que abre o Claude já com o prompt pré-preenchido (`?q=`).
Uri buildClaudeLaunchUri(String prompt) =>
    Uri.https('claude.ai', '/new', {'q': prompt});

/// Monta a URL que abre o ChatGPT já com o prompt pré-preenchido (`?q=`).
Uri buildChatGptLaunchUri(String prompt) =>
    Uri.https('chatgpt.com', '/', {'q': prompt});

/// Alvos nativos suportados para abertura direta do app de IA (com fallback web).
enum AiAppTarget {
  claude(
    displayName: 'Claude',
    androidPackage: 'com.anthropic.claude',
    iosAppUrls: ['claude://'],
  ),
  chatGpt(
    displayName: 'ChatGPT',
    androidPackage: 'com.openai.chatgpt',
    iosAppUrls: ['chatgpt://'],
  );

  const AiAppTarget({
    required this.displayName,
    required this.androidPackage,
    required this.iosAppUrls,
  });

  final String displayName;
  final String androidPackage;
  final List<String> iosAppUrls;
}
