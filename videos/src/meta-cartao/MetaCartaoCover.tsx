import {ReelCover} from "../components/ReelCover";
import {computeMonthSummary, formatCents, type AppFlowItem} from "../lib/appEngine";
import {gold, goldSoft, ink, inkElevated, negative, negativeSoft, positive, positiveSoft, tabular, textPrimary, textSecondary} from "../theme";

const INCOMES: AppFlowItem[] = [{name: "Salário", amountCents: 500000, isDone: true}];
const EXPENSES: AppFlowItem[] = [
  {name: "Aluguel", amountCents: 180000, isDone: true},
  {name: "Contas fixas", amountCents: 70000, isDone: false},
];

const openUnderSummary = computeMonthSummary({
  incomes: INCOMES,
  expenses: EXPENSES,
  cards: [{id: 1, name: "Cartão Nubank", goalCents: 120000, actualCents: 90000, isDone: false}],
});

const overSummary = computeMonthSummary({
  incomes: INCOMES,
  expenses: EXPENSES,
  cards: [{id: 1, name: "Cartão Nubank", goalCents: 120000, actualCents: 150000, isDone: false}],
});

const paidSummary = computeMonthSummary({
  incomes: INCOMES,
  expenses: EXPENSES,
  cards: [{id: 1, name: "Cartão Nubank", goalCents: 120000, actualCents: 90000, isDone: true}],
});

/** Capa 1080x1920 espelhando o hero card real de Metas dos cartões e Resumo do mês. */
export const MetaCartaoCover: React.FC = () => (
  <ReelCover
    kicker="CONTROLE DE CARTÃO"
    title={
      <>
        Cartão <span style={{color: gold}}>não é</span>
        <br />
        despesa fixa
      </>
    }
    subtitle="Previsto no app usa a meta em aberto e o valor real ao pagar"
    art={
      <g style={tabular}>
        {/* Card esquerdo: Metas dos cartões real (R$ 900 de R$ 1.200) */}
        <rect
          x={52}
          y={48}
          width={450}
          height={304}
          rx={24}
          fill={ink}
          stroke="rgba(247, 187, 50, 0.35)"
          strokeWidth={2}
        />
        <text x={80} y={94} fill={textPrimary} fontSize={22} fontWeight={700}>
          Cartão Nubank
        </text>
        <text x={474} y={94} textAnchor="end" fill={positive} fontSize={22} fontWeight={800}>
          {openUnderSummary.cards[0].progress.percent}%
        </text>
        <rect x={80} y={114} width={394} height={14} rx={7} fill={inkElevated} />
        <rect
          x={80}
          y={114}
          width={Math.round(394 * openUnderSummary.cards[0].progress.fraction)}
          height={14}
          rx={7}
          fill={positive}
        />
        <text x={80} y={154} fill={textSecondary} fontSize={18} fontWeight={600}>
          {formatCents(openUnderSummary.cards[0].spentCents)} de{" "}
          {formatCents(openUnderSummary.cards[0].goalCents)}
        </text>
        <text x={474} y={154} textAnchor="end" fill={textSecondary} fontSize={18} fontWeight={600}>
          restam {formatCents(openUnderSummary.cards[0].progress.remainingCents)}
        </text>

        <line x1={80} y1={182} x2={474} y2={182} stroke="rgba(255,255,255,0.1)" strokeWidth={1.5} />

        <rect x={80} y={204} width={394} height={122} rx={16} fill={goldSoft} />
        <text x={100} y={240} fill={gold} fontSize={17} fontWeight={800}>
          RESUMO DO MÊS (EM ABERTO)
        </text>
        <text x={100} y={276} fill={textPrimary} fontSize={21} fontWeight={700}>
          • Faturas: {formatCents(openUnderSummary.invoicesCents)}
        </text>
        <text x={100} y={308} fill={positive} fontSize={19} fontWeight={700}>
          Sobra prevista: {formatCents(openUnderSummary.forecastBalanceCents)}
        </text>

        {/* Card superior direito: Estourou meta */}
        <rect
          x={526}
          y={48}
          width={342}
          height={142}
          rx={22}
          fill={negativeSoft}
          stroke={negative}
          strokeWidth={2}
        />
        <text x={552} y={88} fill={negative} fontSize={17} fontWeight={800}>
          ESTOUROU A META ({overSummary.cards[0].progress.percent}%)
        </text>
        <text x={552} y={126} fill={textPrimary} fontSize={26} fontWeight={800}>
          Faturas: {formatCents(overSummary.invoicesCents)}
        </text>
        <text x={552} y={162} fill={negative} fontSize={19} fontWeight={700}>
          passou {formatCents(-overSummary.cards[0].progress.remainingCents)}
        </text>

        {/* Card inferior direito: Paga */}
        <rect
          x={526}
          y={210}
          width={342}
          height={142}
          rx={22}
          fill={positiveSoft}
          stroke={positive}
          strokeWidth={2}
        />
        <text x={552} y={250} fill={positive} fontSize={17} fontWeight={800}>
          CARTÃO PAGO · VALOR REAL
        </text>
        <text x={552} y={288} fill={textPrimary} fontSize={26} fontWeight={800}>
          Faturas: {formatCents(paidSummary.invoicesCents)}
        </text>
        <text x={552} y={324} fill={positive} fontSize={19} fontWeight={700}>
          Sobra sobe: {formatCents(paidSummary.forecastBalanceCents)}
        </text>
      </g>
    }
  />
);
