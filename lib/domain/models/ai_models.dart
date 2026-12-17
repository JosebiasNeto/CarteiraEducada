import '../../core/month/month_key.dart';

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

/// Modo de visualização/interface do aplicativo.
enum AppLayoutPreset {
  executive('Executivo', 'Foco em metas dos cartões, saldo e resumo do mês'),
  detailed('Detalhado', 'Listas completas com observações da IA e comparações'),
  visual('Visual', 'Gráficos, barras de alocação e visão patrimonial');

  const AppLayoutPreset(this.label, this.description);

  final String label;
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

/// Preferências visuais salvas em `users/{uid}/preferences/ui` (único doc gravável pelo app).
class UiPreferences {
  const UiPreferences({
    this.themeMode = AppThemePreference.system,
    this.colorPreset = AppColorPreset.gold,
    this.layoutPreset = AppLayoutPreset.executive,
    this.density = AppDensity.comfortable,
  });

  final AppThemePreference themeMode;
  final AppColorPreset colorPreset;
  final AppLayoutPreset layoutPreset;
  final AppDensity density;

  UiPreferences copyWith({
    AppThemePreference? themeMode,
    AppColorPreset? colorPreset,
    AppLayoutPreset? layoutPreset,
    AppDensity? density,
  }) => UiPreferences(
    themeMode: themeMode ?? this.themeMode,
    colorPreset: colorPreset ?? this.colorPreset,
    layoutPreset: layoutPreset ?? this.layoutPreset,
    density: density ?? this.density,
  );

  Map<String, Object?> toFirestoreMap(Object serverTimestamp) => {
    'themeMode': themeMode.name,
    'colorPreset': colorPreset.name,
    'layoutPreset': layoutPreset.name,
    'density': density.name,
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
