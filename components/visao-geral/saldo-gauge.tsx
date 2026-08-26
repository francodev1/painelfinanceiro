"use client";

import { AlertTriangle } from "lucide-react";
import { motion } from "motion/react";
import { brl } from "@/lib/format";
import { ALERT, GOLD, OK, TEXT_DIM, PAPER_DIM, LINE } from "@/lib/constants";

export function SaldoGauge({ income, spent }: { income: number; spent: number }) {
  const pct = income > 0 ? Math.min(spent / income, 1.4) : 0;
  const over = spent > income && income > 0;
  const fillPct = Math.min(pct, 1) * 100;
  const barColor = over ? ALERT : pct > 0.85 ? GOLD : OK;

  return (
    <div className="w-full">
      <div className="flex items-baseline justify-between mb-2">
        <span className="text-xs uppercase tracking-wide" style={{ color: TEXT_DIM }}>
          Quanto da renda já foi gasto
        </span>
        <span className="text-sm font-bold" style={{ fontFamily: "ui-monospace, monospace", color: barColor }}>
          {income > 0 ? `${Math.round(pct * 100)}%` : "—"}
        </span>
      </div>
      <div
        className="relative h-4 rounded-full overflow-hidden"
        style={{ background: PAPER_DIM, border: `1px solid ${LINE}` }}
      >
        <motion.div
          className="h-full w-full rounded-full origin-left"
          style={{ background: barColor }}
          animate={{ transform: `scaleX(${fillPct / 100})` }}
          transition={{ duration: 0.5, ease: [0.23, 1, 0.32, 1] }}
        />
      </div>
      {over && (
        <div className="flex items-center gap-1.5 mt-2 text-xs font-semibold" style={{ color: ALERT }}>
          <AlertTriangle size={13} /> Passou da renda em {brl(spent - income)}
        </div>
      )}
    </div>
  );
}
