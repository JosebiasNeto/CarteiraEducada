import '../../core/month/month_key.dart';
import '../../domain/models/ai_models.dart';
import '../../domain/models/models.dart';

/// Contrato de dados do Carteira Educada v2:
/// 100% leitura nos dados financeiros (alimentados via MCP no Firestore).
/// As únicas ações do app são: selecionar relatório visualizado, salvar
/// preferências de UI e desfazer mutações da IA em cascata ordenada.
abstract class FinanceDataSource {
  MonthKey get today;
  DateTime get now;

  Stream<List<Report>> watchReports();
  Stream<AppSettings> watchSettings();
  Stream<List<CreditCard>> watchCards();
  Stream<List<RecurringItem>> watchRecurring();
  Stream<List<AnnualItem>> watchAnnual();
  Stream<List<MonthKey>> watchMonths();
  Stream<List<MonthEntry>> watchEntries(MonthKey month);

  /// Último valor investido informado em cada mês, total e por banco.
  Stream<List<InvestmentSnapshot>> watchInvestmentSnapshots();
  Stream<List<AiInsight>> watchInsights();
  Stream<List<AiMutation>> watchMutations();
  Stream<UiPreferences> watchUiPreferences();

  /// Troca apenas qual relatório o usuário está visualizando no app.
  Future<void> selectReport(int reportId);

  /// Grava as preferências visuais do app (`users/{uid}/preferences/ui`).
  Future<void> saveUiPreferences(UiPreferences prefs);

  /// Desfaz uma ação da IA (e dependentes em ordem reversa) via servidor.
  Future<List<AiMutation>> undoMutation(String mutationId);

  void dispose();
}
