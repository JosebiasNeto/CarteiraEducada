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

  test('guia da Belvo traz links oficiais e prompts de importação', () {
    expect(belvoPanoramaUrl, startsWith('https://panorama.belvo.com'));
    expect(belvoMcpUrl, 'https://panorama-mcp.belvo.com/mcp');
    expect(belvoConnectSteps, isNotEmpty);
    expect(manualExportTips, isNotEmpty);

    final connect = buildBelvoConnectPrompt();
    expect(connect, contains(belvoPanoramaUrl));
    expect(connect, contains(belvoMcpUrl));

    final belvoImport = buildBelvoImportPrompt();
    expect(belvoImport, contains('import_transactions'));
    expect(belvoImport, contains('get_data_import_guide'));
    expect(belvoImport, contains('confirmação'));

    final statements = buildStatementsImportPrompt();
    expect(statements, contains('import_transactions'));
    expect(statements, contains('update_card_invoice'));
  });
}
