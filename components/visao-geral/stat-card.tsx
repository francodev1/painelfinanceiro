import type { LucideIcon } from "lucide-react";
import { brl } from "@/lib/format";
import { OK, OK_BG, ALERT, ALERT_BG, GOLD, GOLD_BG, PAPER_DIM, TEXT, LINE } from "@/lib/constants";

type Tone = "ok" | "alert" | "gold" | "neutral";

export function StatCard({
  label,
  value,
  tone,
  icon: Icon,
}: {
  label: string;
  value: number;
  tone: Tone;
  icon: LucideIcon;
}) {
  const bg = tone === "ok" ? OK_BG : tone === "alert" ? ALERT_BG : tone === "gold" ? GOLD_BG : PAPER_DIM;
  const fg = tone === "ok" ? OK : tone === "alert" ? ALERT : tone === "gold" ? GOLD : TEXT;

  return (
    <div className="rounded-xl p-4 flex flex-col gap-2" style={{ background: bg, border: `1px solid ${LINE}` }}>
      <div className="flex items-center justify-between">
        <span className="text-xs uppercase tracking-wide" style={{ color: fg, opacity: 0.85 }}>
          {label}
        </span>
        <Icon size={16} color={fg} />
      </div>
      <span
        className="text-xl font-bold"
        style={{ fontFamily: "ui-monospace, monospace", fontVariantNumeric: "tabular-nums", color: fg }}
      >
        {brl(value)}
      </span>
    </div>
  );
}
