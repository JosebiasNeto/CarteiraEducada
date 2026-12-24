import '../../core/month/month_key.dart';
import 'home_analyzers.dart';

/// Paleta de cores escolhida pelo usuário dentro do aplicativo.
enum AppColorPreset {
  gold('Ouro clássico'),
  emerald('Esmeralda'),
  sapphire('Safira'),
  terracotta('Terracota'),
  violet('Violeta'),
  slate('Grafite');

  const AppColorPreset(this.label);

  final String label;
}

/// Os 10 modos antigos do Início. Não têm mais efeito (D45): o campo só é
/// mantido no documento porque as versões anteriores do app ainda o leem.
enum AppLayoutPreset {
  executive(
    'Executivo',
    'Executivo',
    'Foco equilibrado em metas dos cartões, totais do mês, sobra e alertas curtos',
  ),
  cardFocus(
    'Foco no Cartão',
    'Cartões',
    'Gasto fechado dos cartões e quanto ainda falta gastar na meta em destaque',
  ),
  categoryRadar(
    'Radar de Categorias',
    'Categorias',
    'Categorizador de gastos visível no topo com barras e cores por categoria',
  ),
  investorFirst(
    'Investidor',
    'Investidor',
    'Valor investido, sobra para investir e projeção em destaque',
  ),
  cashflowPulse(
    'Pulso do Caixa',
    'Caixa',
    'Contraste entre realizado até agora e saldo livre restante no mês',
  ),
  minimalZen(
    'Minimalista',
    'Minimal',
    'Apenas os 3 números essenciais do mês, sem excesso de cards',
  ),
  detailed(
    'Detalhado',
    'Detalhado',
    'Resumo expandido, últimos lançamentos e mais leituras da IA',
  ),
  visual(
    'Visual',
    'Visual',
    'Barra proporcional de alocação no topo combinando despesas, cartões e sobra',
  ),
  budgetEnvelope(
    'Envelopes / Orçamento',
    'Envelopes',
    'Renda dividida em blocos: Essenciais do caixa, Cartões e Sobra p/ investir',
  ),
  aiCoach(
    'Copiloto IA',
    'IA',
    'Insights, alertas e recomendações da sua IA em primeiro plano',
  );

  const AppLayoutPreset(this.label, this.shortLabel, this.description);

  final String label;
  final String shortLabel;
  final String description;
}

/// Densidade visual das listas e cartões.
enum AppDensity {
  comfortable('Confortável'),
  compact('Compacta');

  const AppDensity(this.label);

  final String label;
}

/// Preferência de tema claro/escuro.
enum AppThemePreference {
  system('Sistema'),
  light('Claro'),
  dark('Escuro');

  const AppThemePreference(this.label);

  final String label;
}

final _hexRegex = RegExp(r'^#[0-9A-Fa-f]{6}$');

/// Sanitiza string hexadecimal de cor `#RRGGBB` ou retorna `null`.
String? sanitizeHexColor(Object? raw) {
  if (raw is! String) return null;
  final trimmed = raw.trim();
  if (!_hexRegex.hasMatch(trimmed)) return null;
  return trimmed.toUpperCase();
}

Map<String, String> _parseColorMap(Object? raw, {required int maxEntries}) {
  if (raw is! Map) return const {};
  final out = <String, String>{};
  for (final entry in raw.entries) {
    if (out.length >= maxEntries) break;
    final key = '${entry.key}'.trim();
    final hex = sanitizeHexColor(entry.value);
    if (key.isNotEmpty && hex != null) {
      out[key] = hex;
    }
  }
  return Map.unmodifiable(out);
}

/// Preferências visuais salvas em `users/{uid}/preferences/ui` (único doc gravável pelo app).
class UiPreferences {
  const UiPreferences({
    this.themeMode = AppThemePreference.system,
    this.colorPreset = AppColorPreset.gold,
    this.layoutPreset = AppLayoutPreset.executive,
    this.density = AppDensity.comfortable,
    this.showCategoryBreakdown = false,
    this.variancePositiveHex,
    this.varianceWarningHex,
    this.varianceNegativeHex,
    this.cardColors = const {},
    this.categoryColors = const {},
    this.homeAnalyzers = const HomeAnalyzersPrefs(),
  });

  final AppThemePreference themeMode;
  final AppColorPreset colorPreset;
  final AppLayoutPreset layoutPreset;
  final AppDensity density;

  /// Sem efeito desde a D45; mantido para as versões anteriores do app.
  final bool showCategoryBreakdown;

  /// Cores opcionais (#RRGGBB) para as variâncias do mês.
  final String? variancePositiveHex;
  final String? varianceWarningHex;
  final String? varianceNegativeHex;

  /// Cores opcionais (#RRGGBB) por cartão (ex.: `{"Nubank •1234": "#820AD1"}`).
  final Map<String, String> cardColors;

  /// Cores opcionais (#RRGGBB) por categoria (ex.: `{"Alimentação": "#F97316"}`).
  final Map<String, String> categoryColors;

  /// Ordem e visibilidade dos analisadores do Início.
  final HomeAnalyzersPrefs homeAnalyzers;

  UiPreferences copyWith({
    AppThemePreference? themeMode,
    AppColorPreset? colorPreset,
    AppLayoutPreset? layoutPreset,
    AppDensity? density,
    bool? showCategoryBreakdown,
    String? variancePositiveHex,
    bool clearVariancePositive = false,
    String? varianceWarningHex,
    bool clearVarianceWarning = false,
    String? varianceNegativeHex,
    bool clearVarianceNegative = false,
    Map<String, String>? cardColors,
    Map<String, String>? categoryColors,
    HomeAnalyzersPrefs? homeAnalyzers,
  }) => UiPreferences(
    themeMode: themeMode ?? this.themeMode,
    colorPreset: colorPreset ?? this.colorPreset,
    layoutPreset: layoutPreset ?? this.layoutPreset,
    density: density ?? this.density,
    showCategoryBreakdown: showCategoryBreakdown ?? this.showCategoryBreakdown,
    variancePositiveHex: clearVariancePositive
        ? null
        : (variancePositiveHex ?? this.variancePositiveHex),
    varianceWarningHex: clearVarianceWarning
        ? null
        : (varianceWarningHex ?? this.varianceWarningHex),
    varianceNegativeHex: clearVarianceNegative
        ? null
        : (varianceNegativeHex ?? this.varianceNegativeHex),
    cardColors: cardColors ?? this.cardColors,
    categoryColors: categoryColors ?? this.categoryColors,
    homeAnalyzers: homeAnalyzers ?? this.homeAnalyzers,
  );

  Map<String, Object?> toFirestoreMap(Object serverTimestamp) => {
    'themeMode': themeMode.name,
    'colorPreset': colorPreset.name,
    'layoutPreset': layoutPreset.name,
    'density': density.name,
    'showCategoryBreakdown': showCategoryBreakdown,
    'variancePositiveHex': sanitizeHexColor(variancePositiveHex),
    'varianceWarningHex': sanitizeHexColor(varianceWarningHex),
    'varianceNegativeHex': sanitizeHexColor(varianceNegativeHex),
    'cardColors': _parseColorMap(cardColors, maxEntries: 30),
    'categoryColors': _parseColorMap(categoryColors, maxEntries: 40),
    'homeAnalyzers': homeAnalyzers.toMap(),
    'updatedAt': serverTimestamp,
  };

  factory UiPreferences.fromMap(Map<String, Object?>? map) {
    if (map == null) return const UiPreferences();
    T parseEnum<T extends Enum>(List<T> values, Object? raw, T fallback) {
      if (raw is! String) return fallback;
      for (final v in values) {
        if (v.name == raw) return v;
      }
      return fallback;
    }

    return UiPreferences(
      themeMode: parseEnum(
        AppThemePreference.values,
        map['themeMode'],
        AppThemePreference.system,
      ),
      colorPreset: parseEnum(
        AppColorPreset.values,
        map['colorPreset'],
        AppColorPreset.gold,
      ),
      layoutPreset: parseEnum(
        AppLayoutPreset.values,
        map['layoutPreset'],
        AppLayoutPreset.executive,
      ),
      density: parseEnum(
        AppDensity.values,
        map['density'],
        AppDensity.comfortable,
      ),
      showCategoryBreakdown: map['showCategoryBreakdown'] == true,
      variancePositiveHex: sanitizeHexColor(map['variancePositiveHex']),
      varianceWarningHex: sanitizeHexColor(map['varianceWarningHex']),
      varianceNegativeHex: sanitizeHexColor(map['varianceNegativeHex']),
      cardColors: _parseColorMap(map['cardColors'], maxEntries: 30),
      categoryColors: _parseColorMap(map['categoryColors'], maxEntries: 40),
      homeAnalyzers: HomeAnalyzersPrefs.fromMap(map['homeAnalyzers']),
    );
  }
}

enum MutationStatus { applied, undone }

/// Registro imutável de cada alteração realizada pela IA via MCP.
class AiMutation {
  const AiMutation({
    required this.id,
    required this.seq,
    required this.createdAt,
    required this.toolName,
    required this.clientName,
    required this.summary,
    required this.entityKey,
    this.dependsOnEntities = const [],
    this.status = MutationStatus.applied,
    this.undoneAt,
    this.undoneByRootId,
  });

  final String id;
  final int seq;
  final DateTime createdAt;
  final String toolName;
  final String clientName;
  final String summary;
  final String entityKey;
  final List<String> dependsOnEntities;
  final MutationStatus status;
  final DateTime? undoneAt;
  final String? undoneByRootId;

  bool get isApplied => status == MutationStatus.applied;
  bool get isUndone => status == MutationStatus.undone;

  AiMutation copyWith({
    MutationStatus? status,
    DateTime? undoneAt,
    String? undoneByRootId,
  }) => AiMutation(
    id: id,
    seq: seq,
    createdAt: createdAt,
    toolName: toolName,
    clientName: clientName,
    summary: summary,
    entityKey: entityKey,
    dependsOnEntities: dependsOnEntities,
    status: status ?? this.status,
    undoneAt: undoneAt ?? this.undoneAt,
    undoneByRootId: undoneByRootId ?? this.undoneByRootId,
  );
}

enum InsightSeverity { info, warning, positive }

/// Card de análise ou alerta publicado pela IA no Firestore.
class AiInsight {
  const AiInsight({
    required this.id,
    required this.title,
    required this.body,
    this.severity = InsightSeverity.info,
    this.monthKey,
    required this.createdAt,
    this.dismissed = false,
  });

  final String id;
  final String title;
  final String body;
  final InsightSeverity severity;
  final MonthKey? monthKey;
  final DateTime createdAt;
  final bool dismissed;
}
