import {Img, staticFile} from "remotion";
import {
  ChevronLeft,
  ChevronRight,
  CalendarClock,
  Home,
  CalendarDays,
  PiggyBank,
  Settings,
} from "lucide-react";
import {fontFamily, gold, ink, tabular} from "../../theme";

export type AppTab = "inicio" | "mes" | "base" | "investimentos" | "config";

/** Cores exatas do tema claro do app (`AppPalette` em `lib/design_system/tokens/app_colors.dart`). */
export const appLight = {
  canvas: "#F6F5F0",
  card: "#FFFFFF",
  subtle: "#EFEDE6",
  border: "#E5E1D6",
  textPrimary: "#0D1319",
  textSecondary: "#54616E",
  textMuted: "#84919E",
  gold: "#F7BB32",
  goldDark: "#9A6500",
  goldSoft: "#FFF5DC",
  heroSurface: "#0D1319",
  heroOnSurface: "#F4F6F8",
  heroMuted: "#9BA8B6",
  heroBorder: "#253240",
  positive: "#0F7B55",
  positiveDark: "#34D399",
  positiveSoft: "#E5F5EE",
  negative: "#C62839",
  negativeDark: "#F87171",
  negativeSoft: "#FDEBED",
};

type Props = {
  activeTab: AppTab;
  title: string;
  monthLabel?: string;
  reportName?: string;
  showLogoInAppBar?: boolean;
  tapTarget?: {x: number; y: number; progress: number} | null;
  children: React.ReactNode;
};

const TABS: Array<{id: AppTab; label: string; Icon: React.ComponentType<{size?: number; color?: string; strokeWidth?: number}>}> = [
  {id: "inicio", label: "Início", Icon: Home},
  {id: "mes", label: "Mês atual", Icon: CalendarDays},
  {id: "base", label: "Mês base", Icon: CalendarClock},
  {id: "investimentos", label: "Invest.", Icon: PiggyBank},
  {id: "config", label: "Config.", Icon: Settings},
];

/**
 * Moldura fiel ao aplicativo Flutter (tema claro com hero cards escuros),
 * dimensionada em 780x1260 para caber acima das legendas no 1080x1920 sem corte.
 */
export const AppPhoneFrame: React.FC<Props> = ({
  activeTab,
  title,
  monthLabel,
  reportName = "Relatório padrão",
  showLogoInAppBar = false,
  tapTarget = null,
  children,
}) => {
  const showTap = tapTarget && tapTarget.progress > 0 && tapTarget.progress < 1;

  return (
    <div
      style={{
        position: "absolute",
        left: 150,
        top: 118,
        width: 780,
        height: 1260,
        borderRadius: 56,
        background: "#161E27",
        padding: 12,
        boxShadow:
          "0 36px 90px rgba(0, 0, 0, 0.72), 0 0 0 2px rgba(247, 187, 50, 0.25)",
        fontFamily,
      }}
    >
      <div
        style={{
          position: "relative",
          width: "100%",
          height: "100%",
          borderRadius: 46,
          background: appLight.canvas,
          overflow: "hidden",
          display: "flex",
          flexDirection: "column",
        }}
      >
        {/* Barra de status */}
        <div
          style={{
            height: 44,
            padding: "12px 28px 0",
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            fontSize: 20,
            fontWeight: 700,
            color: appLight.textPrimary,
            ...tabular,
          }}
        >
          <span>09:41</span>
          <div
            style={{
              width: 118,
              height: 24,
              borderRadius: 999,
              background: ink,
            }}
          />
          <span style={{fontSize: 18, color: appLight.textSecondary}}>100%</span>
        </div>

        {/* AppBar */}
        <div
          style={{
            padding: "14px 28px 10px",
            display: "flex",
            alignItems: "center",
            gap: 14,
          }}
        >
          {showLogoInAppBar ? (
            <Img
              src={staticFile("logo.png")}
              style={{
                width: 44,
                height: 44,
                borderRadius: 11,
                border: `1.5px solid ${gold}`,
              }}
            />
          ) : null}
          <span
            style={{
              fontSize: 34,
              fontWeight: 700,
              color: appLight.textPrimary,
              letterSpacing: -0.6,
            }}
          >
            {title}
          </span>
          {showLogoInAppBar ? (
            <span
              style={{
                padding: "6px 16px",
                borderRadius: 999,
                background: appLight.goldSoft,
                color: appLight.goldDark,
                fontSize: 20,
                fontWeight: 700,
              }}
            >
              {reportName}
            </span>
          ) : null}
        </div>

        {/* MonthHeader opcional */}
        {monthLabel ? (
          <div style={{padding: "2px 24px 8px"}}>
            <div
              style={{
                height: 60,
                borderRadius: 20,
                background: appLight.card,
                border: `1.5px solid ${appLight.border}`,
                display: "flex",
                alignItems: "center",
                justifyContent: "space-between",
                padding: "0 14px",
              }}
            >
              <ChevronLeft size={28} color={appLight.textSecondary} />
              <span
                style={{
                  fontSize: 26,
                  fontWeight: 700,
                  color: appLight.textPrimary,
                }}
              >
                {monthLabel}
              </span>
              <ChevronRight size={28} color={appLight.textSecondary} />
            </div>
          </div>
        ) : null}

        {/* Conteúdo da aba */}
        <div
          style={{
            flex: 1,
            padding: "8px 24px 14px",
            display: "flex",
            flexDirection: "column",
            gap: 14,
            overflow: "hidden",
          }}
        >
          {children}
        </div>

        {/* NavigationBar */}
        <div
          style={{
            height: 98,
            background: appLight.card,
            borderTop: `1.5px solid ${appLight.border}`,
            display: "flex",
            alignItems: "center",
            justifyContent: "space-around",
            padding: "6px 10px 10px",
          }}
        >
          {TABS.map(({id, label, Icon}) => {
            const active = id === activeTab;
            return (
              <div
                key={id}
                style={{
                  display: "flex",
                  flexDirection: "column",
                  alignItems: "center",
                  gap: 6,
                  minWidth: 110,
                }}
              >
                <div
                  style={{
                    padding: "6px 22px",
                    borderRadius: 999,
                    background: active ? appLight.goldSoft : "transparent",
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "center",
                  }}
                >
                  <Icon
                    size={26}
                    color={active ? appLight.goldDark : appLight.textSecondary}
                    strokeWidth={active ? 2.5 : 2}
                  />
                </div>
                <span
                  style={{
                    fontSize: 18,
                    fontWeight: active ? 700 : 500,
                    color: active ? appLight.textPrimary : appLight.textSecondary,
                  }}
                >
                  {label}
                </span>
              </div>
            );
          })}
        </div>

        {/* Indicador de toque animado */}
        {showTap ? (
          <div
            style={{
              position: "absolute",
              left: tapTarget.x - 38,
              top: tapTarget.y - 38,
              width: 76,
              height: 76,
              borderRadius: "50%",
              background: "rgba(247, 187, 50, 0.28)",
              border: `3px solid ${gold}`,
              transform: `scale(${0.65 + tapTarget.progress * 0.55})`,
              opacity: 1 - tapTarget.progress,
              pointerEvents: "none",
            }}
          />
        ) : null}
      </div>
    </div>
  );
};
