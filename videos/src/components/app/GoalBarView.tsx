import {AlertCircle, AlertTriangle} from "lucide-react";
import {formatCents, type GoalProgress} from "../../lib/appEngine";
import {tabular} from "../../theme";
import {appLight} from "./AppPhoneFrame";

type Props = {
  title: string;
  progress: GoalProgress;
  height?: number;
  titleSize?: number;
};

/** Espelho fiel de `_GoalBar` (`lib/features/home/widgets/card_goals_card.dart`). */
export const GoalBarView: React.FC<Props> = ({
  title,
  progress,
  height = 18,
  titleSize = 28,
}) => {
  const color =
    progress.level === "ok"
      ? appLight.positiveDark
      : progress.level === "near"
        ? appLight.gold
        : appLight.negativeDark;

  const remaining = progress.remainingCents;
  const percent = progress.percent;

  return (
    <div style={{display: "flex", flexDirection: "column", gap: 10, width: "100%"}}>
      <div style={{display: "flex", alignItems: "center", gap: 10}}>
        <span
          style={{
            flex: 1,
            fontSize: titleSize,
            fontWeight: 700,
            color: appLight.heroOnSurface,
            letterSpacing: -0.3,
          }}
        >
          {title}
        </span>
        {progress.level === "near" ? (
          <AlertTriangle size={24} color={color} />
        ) : progress.level === "over" ? (
          <AlertCircle size={24} color={color} />
        ) : null}
        {percent !== null ? (
          <span
            style={{
              ...tabular,
              fontSize: titleSize,
              fontWeight: 700,
              color,
            }}
          >
            {percent}%
          </span>
        ) : null}
      </div>

      <div
        style={{
          width: "100%",
          height,
          borderRadius: height / 2,
          background: "rgba(255, 255, 255, 0.14)",
          overflow: "hidden",
        }}
      >
        <div
          style={{
            width: `${Math.round(progress.fraction * 100)}%`,
            height: "100%",
            borderRadius: height / 2,
            background: color,
          }}
        />
      </div>

      <div
        style={{
          ...tabular,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          fontSize: 21,
          fontWeight: 500,
        }}
      >
        <span style={{color: appLight.heroMuted}}>
          {formatCents(progress.spentCents)} de {formatCents(progress.goalCents)}
        </span>
        <span
          style={{
            color: remaining < 0 ? appLight.negativeDark : appLight.heroMuted,
          }}
        >
          {remaining < 0
            ? `passou ${formatCents(-remaining)}`
            : `restam ${formatCents(remaining)}`}
        </span>
      </div>
    </div>
  );
};
