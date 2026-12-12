import {AbsoluteFill, useCurrentFrame, useVideoConfig} from "remotion";
import {AppCtaScene} from "../components/AppCtaScene";
import {ExplainerVideo} from "../components/ExplainerVideo";
import {AppPhoneFrame} from "../components/app/AppPhoneFrame";
import {BaseScreenView} from "../components/app/BaseScreenView";
import {HomeScreenView} from "../components/app/HomeScreenView";
import type {AppFlowItem} from "../lib/appEngine";
import {BOUNCY, SMOOTH, ramp, springAt} from "../lib/motion";
import {gold, positive} from "../theme";
import {MetaCartaoCover} from "./MetaCartaoCover";
import {DURATION, SENTENCES, WORDS, at} from "./cues";

const BASE_INCOMES: AppFlowItem[] = [
  {name: "Salário", amountCents: 500000, isDone: true},
];

const BASE_EXPENSES: AppFlowItem[] = [
  {name: "Aluguel", amountCents: 180000, isDone: true},
  {name: "Contas fixas", amountCents: 70000, isDone: false},
];

const CARD_GOAL_CENTS = 120000;

/** Cena 1: Mês base separando Cartões ("Meta de gasto. Não é despesa fixa.") de Despesas fixas. */
const GanchoScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const enter = springAt(frame, fps, 0, SMOOTH);
  const focusCards = frame >= Math.max(24, at("gancho", "cartão"));

  return (
    <AbsoluteFill
      style={{
        opacity: enter,
        transform: `translateY(${(1 - enter) * 24}px)`,
      }}
    >
      <AppPhoneFrame activeTab="base" title="Mês base">
        <BaseScreenView
          incomes={[{name: "Salário", amountCents: 500000}]}
          expenses={[
            {name: "Aluguel", amountCents: 180000},
            {name: "Contas fixas", amountCents: 70000},
          ]}
          cards={[{name: "Cartão Nubank", goalCents: CARD_GOAL_CENTS}]}
          highlightSection={focusCards ? "cards" : "expenses"}
        />
      </AppPhoneFrame>
    </AbsoluteFill>
  );
};

/** Cena 2: Na aba Início, aluguel fica fixo enquanto a fatura varia ao longo do mês. */
const MitoScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const enter = springAt(frame, fps, 0, SMOOTH);

  const t1 = Math.max(20, at("mito", "compras"));
  const t2 = Math.max(t1 + 35, at("mito", "fechada"));
  const t3 = Math.max(t2 + 35, at("mito", "conta"));

  const actualCents =
    frame < t1
      ? 24000
      : frame < t2
        ? 58000
        : frame < t3
          ? 94000
          : 138000;

  return (
    <AbsoluteFill
      style={{
        opacity: enter,
        transform: `scale(${0.96 + enter * 0.04})`,
      }}
    >
      <AppPhoneFrame
        activeTab="inicio"
        title="Início"
        monthLabel="dezembro de 2026"
        showLogoInAppBar
      >
        <HomeScreenView
          data={{
            incomes: BASE_INCOMES,
            expenses: BASE_EXPENSES,
            cards: [
              {
                id: 1,
                name: "Cartão Nubank",
                goalCents: CARD_GOAL_CENTS,
                actualCents,
                isDone: false,
              },
            ],
          }}
          highlight="cards"
        />
      </AppPhoneFrame>
    </AbsoluteFill>
  );
};

/** Cena 3: Meta de R$ 1.200 com fatura em R$ 900 -> Resumo do mês usa a meta inteira (R$ 1.200). */
const MetaScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const enter = springAt(frame, fps, 0, SMOOTH);

  const openFrame = Math.max(40, at("meta", "novecentos"));
  const summaryFrame = Math.max(openFrame + 30, at("meta", "previsto"));
  const actualCents = Math.round(ramp(frame, [openFrame - 18, openFrame + 8], [0, 90000]));

  return (
    <AbsoluteFill
      style={{
        opacity: enter,
        transform: `scale(${0.96 + enter * 0.04})`,
      }}
    >
      <AppPhoneFrame
        activeTab="inicio"
        title="Início"
        monthLabel="dezembro de 2026"
        showLogoInAppBar
      >
        <HomeScreenView
          data={{
            incomes: BASE_INCOMES,
            expenses: BASE_EXPENSES,
            cards: [
              {
                id: 1,
                name: "Cartão Nubank",
                goalCents: CARD_GOAL_CENTS,
                actualCents,
                isDone: false,
              },
            ],
          }}
          highlight={frame >= summaryFrame ? "invoices-row" : "cards"}
        />
      </AppPhoneFrame>
    </AbsoluteFill>
  );
};

/** Cena 4: Fatura sobe para R$ 1.500 -> barra fica vermelha (125%) e o previsto sobe junto na hora. */
const EstouroScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const enter = springAt(frame, fps, 0, BOUNCY);

  const bumpFrame = Math.max(12, at("estouro", "quinhentos"));
  const summaryFrame = Math.max(bumpFrame + 24, at("estouro", "sobe"));
  const actualCents = Math.round(ramp(frame, [bumpFrame - 12, bumpFrame + 14], [90000, 150000]));

  return (
    <AbsoluteFill
      style={{
        opacity: enter,
        transform: `scale(${0.96 + enter * 0.04})`,
      }}
    >
      <AppPhoneFrame
        activeTab="inicio"
        title="Início"
        monthLabel="dezembro de 2026"
        showLogoInAppBar
      >
        <HomeScreenView
          data={{
            incomes: BASE_INCOMES,
            expenses: BASE_EXPENSES,
            cards: [
              {
                id: 1,
                name: "Cartão Nubank",
                goalCents: CARD_GOAL_CENTS,
                actualCents,
                isDone: false,
              },
            ],
          }}
          highlight={frame >= summaryFrame ? "invoices-row" : "cards"}
        />
      </AppPhoneFrame>
    </AbsoluteFill>
  );
};

/** Cena 5: Toca no círculo para pagar a fatura de R$ 900 -> vale o valor real no Resumo do mês. */
const PagoScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const enter = springAt(frame, fps, 0, SMOOTH);

  const tapStart = Math.max(12, at("pago", "paga"));
  const paidAt = tapStart + 16;
  const isPaid = frame >= paidAt;
  const tapProgress =
    frame >= tapStart && frame <= tapStart + 24 ? (frame - tapStart) / 24 : 0;

  return (
    <AbsoluteFill
      style={{
        opacity: enter,
        transform: `scale(${0.96 + enter * 0.04})`,
      }}
    >
      <AppPhoneFrame
        activeTab="inicio"
        title="Início"
        monthLabel="dezembro de 2026"
        showLogoInAppBar
        tapTarget={tapProgress > 0 ? {x: 706, y: 406, progress: tapProgress} : null}
      >
        <HomeScreenView
          data={{
            incomes: BASE_INCOMES,
            expenses: BASE_EXPENSES,
            cards: [
              {
                id: 1,
                name: "Cartão Nubank",
                goalCents: CARD_GOAL_CENTS,
                actualCents: 90000,
                isDone: isPaid,
              },
            ],
          }}
          highlight={isPaid ? "invoices-row" : "paid-circle"}
        />
      </AppPhoneFrame>
    </AbsoluteFill>
  );
};

/** Vídeo piloto 1080x1920 com a tela real do app e cálculos exatos do motor de domínio. */
export const MetaCartaoVideo: React.FC = () => (
  <ExplainerVideo
    voiceover="audio/meta-cartao-vo.mp3"
    words={WORDS}
    sentences={SENTENCES}
    accents={{
      cartão: gold,
      meta: gold,
      previsto: gold,
      real: positive,
      educada: gold,
    }}
    cover={<MetaCartaoCover />}
    scenes={[
      {name: "gancho", durationInFrames: DURATION.gancho, node: <GanchoScene />},
      {name: "mito", durationInFrames: DURATION.mito, enter: "slide", node: <MitoScene />},
      {name: "meta", durationInFrames: DURATION.meta, enter: "fade", node: <MetaScene />},
      {name: "estouro", durationInFrames: DURATION.estouro, enter: "slide", node: <EstouroScene />},
      {name: "pago", durationInFrames: DURATION.pago, enter: "fade", node: <PagoScene />},
      {
        name: "cta",
        durationInFrames: DURATION.cta,
        enter: "slide",
        node: <AppCtaScene headline="Defina uma meta por cartão no" highlight="Carteira Educada" />,
      },
    ]}
  />
);
