import 'package:carteira_educada/domain/rules/ai_connect_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('prompts de onboarding incluem URL do MCP e link de conectores', () {
    final claudePrompt = buildClaudeOnboardingPrompt();
    expect(claudePrompt, contains(mcpServerUrl));
    expect(claudePrompt, contains(claudeConnectorsUrl));
    expect(claudePrompt, contains('get_onboarding_status'));

    final chatGptPrompt = buildChatGptOnboardingPrompt();
    expect(chatGptPrompt, contains(mcpServerUrl));
    expect(chatGptPrompt, contains(chatGptConnectorsUrl));
    expect(chatGptPrompt, contains('Modo Desenvolvedor'));
  });

  test('URIs de lançamento pré-preenchem parâmetro q corretamente', () {
    final prompt = buildClaudeOnboardingPrompt();
    final claudeUri = buildClaudeLaunchUri(prompt);
    expect(claudeUri.scheme, 'https');
    expect(claudeUri.host, 'claude.ai');
    expect(claudeUri.path, '/new');
    expect(claudeUri.queryParameters['q'], prompt);

    final chatPrompt = buildChatGptOnboardingPrompt();
    final chatUri = buildChatGptLaunchUri(chatPrompt);
    expect(chatUri.scheme, 'https');
    expect(chatUri.host, 'chatgpt.com');
    expect(chatUri.path, '/');
    expect(chatUri.queryParameters['q'], chatPrompt);
  });

  test('AiAppTarget define pacotes Android e URL schemes iOS esperados', () {
    expect(AiAppTarget.claude.displayName, 'Claude');
    expect(AiAppTarget.claude.androidPackage, 'com.anthropic.claude');
    expect(AiAppTarget.claude.iosAppUrls, ['claude://']);

    expect(AiAppTarget.chatGpt.displayName, 'ChatGPT');
    expect(AiAppTarget.chatGpt.androidPackage, 'com.openai.chatgpt');
    expect(AiAppTarget.chatGpt.iosAppUrls, ['chatgpt://']);
  });

  test('catálogo de conectores gratuitos e prompts de importação', () {
    final names = openFinanceConnectors.map((c) => c.name).join(' ');
    expect(names, contains('Cumbuca'));
    expect(names, contains('Belvo'));
    expect(names, contains('UPX'));
    final urls = openFinanceConnectors.map((c) => c.mcpUrl).toList();
    expect(urls, contains('https://mcp.cumbuca.com/mcp'));
    expect(urls, contains('https://panorama-mcp.belvo.com/mcp'));
    expect(multiConnectorTip, contains('mais de um conector'));
    expect(connectorSteps, isNotEmpty);
    expect(manualExportTips, isNotEmpty);

    final guide = buildConnectorGuidePrompt();
    expect(guide, contains('https://mcp.cumbuca.com/mcp'));
    expect(guide, contains('mais de um conector'));

    final importPrompt = buildOpenFinanceImportPrompt();
    expect(importPrompt, contains('import_transactions'));
    expect(importPrompt, contains('get_data_import_guide'));
    expect(importPrompt, contains('confirmação'));

    final statements = buildStatementsImportPrompt();
    expect(statements, contains('import_transactions'));
    expect(statements, contains('update_card_invoice'));
  });
}
