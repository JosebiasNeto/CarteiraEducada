/// Regras puras para links de conexão e prompts guiados do Claude e ChatGPT.
library;

const String mcpServerUrl = 'https://carteiraeducada.web.app/mcp';
const String claudeConnectorsUrl = 'https://claude.ai/settings/connectors';
const String chatGptConnectorsUrl = 'https://chatgpt.com/#settings/Connectors';

/// Conector gratuito de Open Finance que a IA do usuário pode usar.
class OpenFinanceConnector {
  const OpenFinanceConnector({
    required this.name,
    required this.siteUrl,
    required this.summary,
    this.mcpUrl,
  });

  final String name;

  /// URL do servidor MCP para colar no conector personalizado.
  /// Nula quando o provedor entrega a URL no painel após o cadastro.
  final String? mcpUrl;

  /// Site do provedor (consentimento ou cadastro).
  final String siteUrl;

  final String summary;
}

/// Conectores gratuitos conhecidos. O usuário pode usar mais de um.
const List<OpenFinanceConnector> openFinanceConnectors = <OpenFinanceConnector>[
  OpenFinanceConnector(
    name: 'Cumbuca',
    mcpUrl: 'https://mcp.cumbuca.com/mcp',
    siteUrl: 'https://cumbuca.com',
    summary:
        'Gratuito e sem criar conta: você informa o CPF e autoriza o banco.',
  ),
  OpenFinanceConnector(
    name: 'Belvo',
    mcpUrl: 'https://panorama-mcp.belvo.com/mcp',
    siteUrl: 'https://panorama.belvo.com',
    summary:
        'Autorize seus dados no portal da Belvo e depois adicione o conector.',
  ),
  OpenFinanceConnector(
    name: 'UPX (Banco MCP)',
    siteUrl: 'https://banco.mcp.ai',
    summary: 'Crie a conta grátis, conecte o banco e copie a URL do conector no painel.',
  ),
];

/// Página pública com o passo a passo de conexão e importação de dados.
const String connectGuideUrl = 'https://carteiraeducada.web.app/conectar.html';

/// Explica por que vale usar mais de um conector.
const String multiConnectorTip =
    'Esses conectores costumam liberar de graça o acesso a uma conta (ou a um '
    'número limitado de consultas). Se você tem mais de uma conta ou banco, use '
    'mais de um conector e peça à IA para juntar tudo no Carteira Educada. '
    'As condições mudam: confirme os limites no site de cada provedor.';

/// Passos para o usuário conectar um conector de Open Finance à própria IA.
const List<String> connectorSteps = <String>[
  'Escolha um conector da lista (ou mais de um, se tiver várias contas).',
  'No Claude ou ChatGPT, adicione um conector personalizado com a URL dele.',
  'Autorize seu banco quando pedir. O acesso é só de leitura e você revoga quando quiser.',
  'Volte aqui e toque em "Importar meus dados" para a IA trazer seus últimos 3 meses.',
];

/// Dicas de exportação de extratos e faturas para quem não usa conectores.
const List<String> manualExportTips = <String>[
  'Prefira CSV ou OFX; PDF também funciona.',
  'Nubank: app > Conta > Extrato > Exportar. Fatura: Cartão > Fatura > Exportar CSV.',
  'Itaú, Bradesco, BB, Santander, Caixa: internet banking > Extrato > Salvar/Exportar (OFX ou PDF).',
  'Inter, C6, PicPay, Mercado Pago: app > Extrato > compartilhar/baixar (PDF ou CSV).',
  'Envie os últimos 3 meses de cada conta e a fatura (ou prints legíveis) de cada cartão.',
];

String _connectorList() => [
  for (final c in openFinanceConnectors)
    '- ${c.name}: ${c.mcpUrl ?? 'copie a URL no painel'} (${c.siteUrl})',
].join('\n');

/// Prompt para a IA guiar a conexão de conectores de Open Finance.
String buildConnectorGuidePrompt() =>
    'Quero conectar um conector gratuito de Open Finance na minha IA para alimentar o Carteira Educada. '
    'Se eu tiver mais de uma conta ou banco, quero usar mais de um conector.\n'
    'Conectores:\n${_connectorList()}\n'
    'Me guie um passo por vez, até eu confirmar que deu certo:\n'
    '1. Me ajude a escolher o conector e me mande o link do site dele.\n'
    '2. Me ensine a adicionar um conector personalizado com a URL (Claude: $claudeConnectorsUrl; ChatGPT: $chatGptConnectorsUrl).\n'
    '3. Quando eu avisar que conectei, siga para a importação dos meus últimos 3 meses.';

/// Prompt para importar os últimos 3 meses via conectores de Open Finance.
String buildOpenFinanceImportPrompt() =>
    'Use os conectores de Open Finance ativos nesta conversa (Cumbuca, Belvo, UPX ou outro) para listar minhas contas e '
    'transações dos últimos 3 meses e importe no meu Carteira Educada via MCP. Se eu tiver mais de um conector, junte todos.\n'
    'Se nenhum conector estiver ativo, chame `get_data_import_guide` no Carteira Educada e me guie.\n'
    'Separe caixa (Pix, boleto, débito, salário), pagamentos de fatura e compras de cartão. '
    'Rode `import_transactions` com `dryRun: true` com todo o caixa, contas fixas inclusive, me mostre o resumo '
    '(importadas, duplicadas, ignoradas), proponha itens fixos e metas dos cartões e, depois da minha confirmação, cadastre os itens e importe o caixa.';

/// Prompt para importar extratos e faturas enviados manualmente na conversa.
String buildStatementsImportPrompt() =>
    'Vou te enviar extratos bancários dos últimos 3 meses e a fatura (ou prints) dos meus cartões. '
    'Se precisar, chame `get_data_import_guide` no Carteira Educada para me explicar como exportar.\n'
    'Separe caixa, pagamentos de fatura e compras de cartão, rode `import_transactions` com `dryRun: true` '
    'para todo o caixa, contas fixas inclusive, atualize as faturas com `update_card_invoice` e só grave esta primeira importação depois da minha confirmação, sem duplicar.';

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
