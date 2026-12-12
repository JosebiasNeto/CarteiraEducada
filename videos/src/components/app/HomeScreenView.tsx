import {ArrowDown, ArrowUp, CheckCircle2, ChevronUp, Circle} from "lucide-react";
import {computeMonthSummary, formatCents, type AppMonthInput} from "../../lib/appEngine";
import {gold, tabular} from "../../theme";
import {appLight} from "./AppPhoneFrame";
import {GoalBarView} from "./GoalBarView";

export type HomeHighlight = "cards" | "summary" | "invoices-row" | "paid-circle";

type Props = {
  data: AppMonthInput;
  highlight?: HomeHighlight;
  expandSummary?: boolean;
};

const Row: React.FC<{
  label: string;
  cents: number;
  bold?: boolean;
  color?: string;
  highlighted?: boolean;
}> = ({label, cents, bold = false, color, highlighted = false}) => (
  <div
    style={{
      display: "flex",
      alignItems: "center",
      justifyContent: "space-between",
      padding: highlighted ? "8px 12px" : "6px 0",
      borderRadius: highlighted ? 12 : 0,
      background: highlighted ? appLight.goldSoft : "transparent",
      border: highlighted ? `1.5px solid ${gold}` : "none",
    }}
  >
    <span
      style={{
        fontSize: 23,
        fontWeight: bold ? 700 : 500,
        color: color ?? (bold ? appLight.textPrimary : appLight.textSecondary),
      }}
    >
      {label}
    </span>
    <span
      style={{
        ...tabular,
        fontSize: bold ? 25 : 23,
        fontWeight: bold ? 700 : 600,
        color: color ?? appLight.textPrimary,
      }}
    >
      {formatCents(cents)}
    </span>
  </div>
);

/** Espelho fiel da aba `Início` (`lib/features/home/screens/home_screen.dart`). */
export const HomeScreenView: React.FC<Props> = ({
  data,
  highlight,
  expandSummary = true,
}) => {
  const summary = computeMonthSummary(data);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: 14}}>
      {/* CardGoalsCard (Hero Card escuro) */}
      <div
        style={{
          borderRadius: 26,
          background: appLight.heroSurface,
          border:
            highlight === "cards"
              ? `2.5px solid ${gold}`
              : `1.5px solid ${appLight.heroBorder}`,
          boxShadow:
            highlight === "cards"
              ? "0 0 0 4px rgba(247, 187, 50, 0.2)"
              : "none",
          overflow: "hidden",
        }}
      >
        <div style={{padding: "22px 26px 20px", display: "flex", alignItems: "flex-start", gap: 12}}>
          <div style={{flex: 1}}>
            <GoalBarView
              title="Metas dos cartões"
              progress={summary.cardsProgress}
              height={18}
              titleSize={28}
            />
          </div>
          <ChevronUp size={26} color={gold} />
        </div>

        {summary.cards.map((c) => (
          <div
            key={c.card.id}
            style={{
              borderTop: `1px solid ${appLight.heroBorder}`,
              padding: "18px 18px 18px 26px",
              display: "flex",
              alignItems: "center",
              gap: 14,
            }}
          >
            <div style={{flex: 1}}>
              <GoalBarView
                title={c.card.isDone ? `${c.card.name} · paga` : c.card.name}
                progress={c.progress}
                height={12}
                titleSize={24}
              />
            </div>
            <div
              style={{
                padding: 8,
                borderRadius: 999,
                background:
                  highlight === "paid-circle"
                    ? "rgba(247, 187, 50, 0.22)"
                    : "transparent",
                border:
                  highlight === "paid-circle" ? `2px solid ${gold}` : "none",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
              }}
            >
              {c.card.isDone ? (
                <CheckCircle2 size={34} color={appLight.positiveDark} />
              ) : (
                <Circle size={34} color={appLight.heroMuted} />
              )}
            </div>
          </div>
        ))}
      </div>

      {/* TotalCard: Despesas gerais & Receitas totais */}
      <div
        style={{
          borderRadius: 24,
          background: appLight.card,
          border: `1.5px solid ${appLight.border}`,
          padding: "16px 22px",
          display: "flex",
          alignItems: "center",
          gap: 16,
        }}
      >
        <div
          style={{
            width: 48,
            height: 48,
            borderRadius: 14,
            background: appLight.negativeSoft,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          <ArrowDown size={24} color={appLight.negative} />
        </div>
        <span style={{flex: 1, fontSize: 25, fontWeight: 700, color: appLight.textPrimary}}>
          Despesas gerais
        </span>
        <span style={{...tabular, fontSize: 27, fontWeight: 700, color: appLight.textPrimary}}>
          {formatCents(summary.expensesCents)}
        </span>
      </div>

      <div
        style={{
          borderRadius: 24,
          background: appLight.card,
          border: `1.5px solid ${appLight.border}`,
          padding: "16px 22px",
          display: "flex",
          alignItems: "center",
          gap: 16,
        }}
      >
        <div
          style={{
            width: 48,
            height: 48,
            borderRadius: 14,
            background: appLight.positiveSoft,
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          <ArrowUp size={24} color={appLight.positive} />
        </div>
        <span style={{flex: 1, fontSize: 25, fontWeight: 700, color: appLight.textPrimary}}>
          Receitas totais
        </span>
        <span style={{...tabular, fontSize: 27, fontWeight: 700, color: appLight.positive}}>
          {formatCents(summary.incomesCents)}
        </span>
      </div>

      {/* Resumo do mês */}
      <div
        style={{
          borderRadius: 26,
          background: appLight.card,
          border:
            highlight === "summary"
              ? `2.5px solid ${gold}`
              : `1.5px solid ${appLight.border}`,
          padding: "20px 24px",
          display: "flex",
          flexDirection: "column",
          gap: 8,
        }}
      >
        <div style={{display: "flex", alignItems: "center", justifyContent: "space-between"}}>
          <span style={{fontSize: 27, fontWeight: 700, color: appLight.textPrimary}}>
            Resumo do mês
          </span>
          <ChevronUp size={24} color={appLight.textSecondary} />
        </div>

        <Row
          label="Receita − gasto até agora"
          cents={summary.availableNowCents}
          bold
          color={
            summary.availableNowCents < 0 ? appLight.negative : appLight.positive
          }
        />
        <Row
          label="Receita − gasto previsto"
          cents={summary.forecastBalanceCents}
          bold
          color={
            summary.forecastBalanceCents < 0
              ? appLight.negative
              : appLight.positive
          }
        />

        {expandSummary ? (
          <>
            <div style={{height: 1.5, background: appLight.border, margin: "4px 0"}} />
            <Row label="Receita prevista" cents={summary.incomesCents} />
            <Row label="Gasto até agora" cents={summary.spentCents} />
            <Row label="Gasto previsto" cents={summary.forecastSpentCents} />
            <Row label="• Despesas" cents={summary.expensesCents} />
            <Row
              label="• Faturas dos cartões"
              cents={summary.invoicesCents}
              highlighted={highlight === "invoices-row"}
            />
          </>
        ) : null}
      </div>
    </div>
  );
};
