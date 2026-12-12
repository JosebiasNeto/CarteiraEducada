import {ChevronUp, CreditCard} from "lucide-react";
import {computeBaseTotals, formatCents} from "../../lib/appEngine";
import {gold, tabular} from "../../theme";
import {appLight} from "./AppPhoneFrame";

export type BaseItem = {name: string; amountCents: number};
export type BaseCardItem = {name: string; goalCents: number};

type Props = {
  incomes: BaseItem[];
  expenses: BaseItem[];
  cards: BaseCardItem[];
  highlightSection?: "cards" | "expenses";
};

/** Espelho fiel da aba `Mês base` (`lib/features/base/screens/base_screen.dart`). */
export const BaseScreenView: React.FC<Props> = ({
  incomes,
  expenses,
  cards,
  highlightSection,
}) => {
  const totals = computeBaseTotals(incomes, expenses, cards);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: 16}}>
      {/* TotalsStrip */}
      <div
        style={{
          borderRadius: 26,
          background: appLight.heroSurface,
          padding: "24px 26px",
          display: "flex",
          flexDirection: "column",
          gap: 10,
        }}
      >
        <span style={{fontSize: 19, fontWeight: 700, letterSpacing: 2, color: gold}}>
          MODELO MENSAL
        </span>
        {[
          {label: "Receitas", cents: totals.incomesCents},
          {label: "Cartões", cents: -totals.invoicesCents},
          {label: "Despesas", cents: -totals.expensesCents},
        ].map((r) => (
          <div
            key={r.label}
            style={{display: "flex", justifyContent: "space-between", alignItems: "center"}}
          >
            <span style={{fontSize: 23, color: appLight.heroMuted}}>{r.label}</span>
            <span style={{...tabular, fontSize: 23, fontWeight: 600, color: appLight.heroOnSurface}}>
              {formatCents(r.cents)}
            </span>
          </div>
        ))}
        <div style={{height: 1.5, background: appLight.heroBorder, margin: "4px 0"}} />
        <div style={{display: "flex", justifyContent: "space-between", alignItems: "center"}}>
          <span style={{fontSize: 24, fontWeight: 600, color: appLight.heroOnSurface}}>
            Sobra para investir
          </span>
          <span
            style={{
              ...tabular,
              fontSize: 32,
              fontWeight: 700,
              color: totals.sobraParaInvestirCents < 0 ? appLight.negativeDark : gold,
            }}
          >
            {formatCents(totals.sobraParaInvestirCents)}
          </span>
        </div>
      </div>

      {/* Cartões */}
      <div
        style={{
          borderRadius: 24,
          background: appLight.card,
          border:
            highlightSection === "cards"
              ? `2.5px solid ${gold}`
              : `1.5px solid ${appLight.border}`,
          boxShadow:
            highlightSection === "cards"
              ? "0 0 0 4px rgba(247, 187, 50, 0.2)"
              : "none",
          overflow: "hidden",
        }}
      >
        <div
          style={{
            padding: "18px 24px",
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
          }}
        >
          <div>
            <div style={{fontSize: 25, fontWeight: 700, color: appLight.textPrimary}}>Cartões</div>
            <div style={{fontSize: 20, color: appLight.textSecondary}}>
              Meta de gasto. Não é despesa fixa.
            </div>
          </div>
          <div style={{display: "flex", alignItems: "center", gap: 10}}>
            <span style={{...tabular, fontSize: 25, fontWeight: 700, color: appLight.textPrimary}}>
              {formatCents(totals.invoicesCents)}
            </span>
            <ChevronUp size={22} color={appLight.textSecondary} />
          </div>
        </div>
        {cards.map((c) => (
          <div
            key={c.name}
            style={{
              borderTop: `1px solid ${appLight.border}`,
              padding: "16px 24px",
              display: "flex",
              alignItems: "center",
              gap: 14,
            }}
          >
            <div
              style={{
                width: 44,
                height: 44,
                borderRadius: 12,
                background: appLight.goldSoft,
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
              }}
            >
              <CreditCard size={22} color={appLight.goldDark} />
            </div>
            <div style={{flex: 1}}>
              <div style={{fontSize: 24, fontWeight: 600, color: appLight.textPrimary}}>
                {c.name}
              </div>
              <div style={{fontSize: 20, color: appLight.textSecondary}}>
                Meta de {formatCents(c.goalCents)}
              </div>
            </div>
            <span style={{...tabular, fontSize: 24, fontWeight: 700, color: appLight.textPrimary}}>
              {formatCents(c.goalCents)}
            </span>
          </div>
        ))}
      </div>

      {/* Despesas fixas */}
      <div
        style={{
          borderRadius: 24,
          background: appLight.card,
          border:
            highlightSection === "expenses"
              ? `2.5px solid ${gold}`
              : `1.5px solid ${appLight.border}`,
          overflow: "hidden",
        }}
      >
        <div
          style={{
            padding: "18px 24px",
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
          }}
        >
          <div>
            <div style={{fontSize: 25, fontWeight: 700, color: appLight.textPrimary}}>
              Despesas fixas
            </div>
            <div style={{fontSize: 20, color: appLight.textSecondary}}>
              Contas de todo mês, sem os cartões
            </div>
          </div>
          <div style={{display: "flex", alignItems: "center", gap: 10}}>
            <span style={{...tabular, fontSize: 25, fontWeight: 700, color: appLight.textPrimary}}>
              {formatCents(totals.expensesCents)}
            </span>
            <ChevronUp size={22} color={appLight.textSecondary} />
          </div>
        </div>
        {expenses.map((e) => (
          <div
            key={e.name}
            style={{
              borderTop: `1px solid ${appLight.border}`,
              padding: "16px 24px",
              display: "flex",
              justifyContent: "space-between",
              alignItems: "center",
            }}
          >
            <span style={{fontSize: 24, fontWeight: 500, color: appLight.textPrimary}}>
              {e.name}
            </span>
            <span style={{...tabular, fontSize: 24, fontWeight: 700, color: appLight.textPrimary}}>
              {formatCents(e.amountCents)}
            </span>
          </div>
        ))}
      </div>
    </div>
  );
};
