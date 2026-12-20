/// Regras puras para links de conexão e prompts guiados do Claude e ChatGPT.
library;

const String mcpServerUrl = 'https://carteiraeducada.web.app/mcp';
const String claudeConnectorsUrl = 'https://claude.ai/settings/connectors';
const String chatGptConnectorsUrl = 'https://chatgpt.com/#settings/Connectors';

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
