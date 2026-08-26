"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { motion } from "motion/react";
import { PieChart, Pie, Cell, ResponsiveContainer, Tooltip, BarChart, Bar, XAxis, YAxis, CartesianGrid } from "recharts";
import { Wallet, CreditCard, Receipt, Landmark, TrendingDown, TrendingUp } from "lucide-react";
import { createClient } from "@/lib/supabase/client";
import { brl } from "@/lib/format";
import { CAT_COLORS, INK, LINE, TEXT_DIM } from "@/lib/constants";
import { SaldoGauge } from "@/components/visao-geral/saldo-gauge";
import { StatCard } from "@/components/visao-geral/stat-card";

interface Props {
  householdId: string;
  mes: string;
  income: number;
  totalSpent: number;
  totalInvoices: number;
  totalDebts: number;
  byCategory: { name: string; value: number }[];
  last6: { mes: string; gasto: number }[];
}

export function VisaoGeralClient({
  householdId,
  mes,
  income,
  totalSpent,
  totalInvoices,
  totalDebts,
  byCategory,
  last6,
}: Props) {
  const router = useRouter();
  const [incomeInput, setIncomeInput] = useState(String(income || ""));
  const totalOutflow = totalSpent + totalInvoices;
  const saldo = income - totalOutflow;

  const saveIncome = async () => {
    const value = Number(incomeInput) || 0;
    const supabase = createClient();
    await supabase
      .from("monthly_income")
      .upsert({ household_id: householdId, month: mes, income: value }, { onConflict: "household_id,month" });
    router.refresh();
  };

  const chartData = last6.map((m) => ({
    mes: m.mes.slice(5, 7) + "/" + m.mes.slice(2, 4),
    gasto: m.gasto,
  }));

  return (
    <div className="flex flex-col gap-5">
      <div className="rounded-xl p-5" style={{ background: INK, color: "#F7F3EA" }}>
        <div className="flex flex-col sm:flex-row sm:items-center gap-4 justify-between">
          <div className="flex-1">
            <label className="flex flex-col gap-1 text-sm">
              <span className="text-xs uppercase tracking-wide" style={{ color: "#9CB3AC" }}>
                Renda total do mês
              </span>
              <input
                type="number"
                value={incomeInput}
                onChange={(e) => setIncomeInput(e.target.value)}
                onBlur={saveIncome}
                className="w-full sm:w-48 px-2 py-1.5 rounded-md text-sm font-semibold"
                style={{
                  fontFamily: "ui-monospace, monospace",
                  background: "#0F241F",
                  border: "1px solid #2E4A42",
                  color: "#F7F3EA",
                }}
              />
            </label>
          </div>
          <div className="flex-1 min-w-[220px]">
            <SaldoGauge income={income} spent={totalOutflow} />
          </div>
          <div className="text-right">
            <div className="text-xs uppercase tracking-wide" style={{ opacity: 0.7 }}>
              Saldo do mês
            </div>
            <div
              className="text-2xl font-bold flex items-center gap-1 justify-end"
              style={{
                fontFamily: "ui-monospace, monospace",
                fontVariantNumeric: "tabular-nums",
                color: saldo < 0 ? "#F0A98F" : "#A9D0B4",
              }}
            >
              {saldo < 0 ? <TrendingDown size={20} /> : <TrendingUp size={20} />}
              {brl(saldo)}
            </div>
          </div>
        </div>
      </div>

      <motion.div
        className="grid grid-cols-2 sm:grid-cols-4 gap-3"
        initial="hidden"
        animate="visible"
        variants={{ visible: { transition: { staggerChildren: 0.05 } } }}
      >
        {[
          { label: "Gastos do mês", value: totalSpent, tone: "alert" as const, icon: Receipt },
          { label: "Renda do mês", value: income, tone: "ok" as const, icon: Wallet },
          { label: "Faturas de cartão", value: totalInvoices, tone: "gold" as const, icon: CreditCard },
          { label: "Total em dívidas", value: totalDebts, tone: "alert" as const, icon: Landmark },
        ].map((card) => (
          <motion.div
            key={card.label}
            variants={{
              hidden: { opacity: 0, transform: "translateY(8px)" },
              visible: { opacity: 1, transform: "translateY(0px)" },
            }}
            transition={{ duration: 0.25, ease: [0.23, 1, 0.32, 1] }}
          >
            <StatCard label={card.label} value={card.value} tone={card.tone} icon={card.icon} />
          </motion.div>
        ))}
      </motion.div>

      <div className="grid sm:grid-cols-2 gap-4">
        <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
          <h3 className="text-sm font-bold mb-3" style={{ fontFamily: "Georgia, serif" }}>
            Gastos por categoria
          </h3>
          {byCategory.length === 0 ? (
            <p className="text-sm" style={{ color: TEXT_DIM }}>
              Nenhum lançamento neste mês ainda.
            </p>
          ) : (
            <div className="flex items-center gap-4">
              <div style={{ width: 140, height: 140 }}>
                <PieChart width={140} height={140}>
                  <Pie
                    data={byCategory}
                    dataKey="value"
                    nameKey="name"
                    cx={70}
                    cy={70}
                    innerRadius={35}
                    outerRadius={65}
                    paddingAngle={1}
                    isAnimationActive={false}
                  >
                    {byCategory.map((_, i) => (
                      <Cell key={i} fill={CAT_COLORS[i % CAT_COLORS.length]} />
                    ))}
                  </Pie>
                  <Tooltip formatter={(v) => brl(Number(v))} />
                </PieChart>
              </div>
              <div className="flex-1 flex flex-col gap-1.5 max-h-[140px] overflow-y-auto pr-1">
                {byCategory.map((c, i) => (
                  <div key={c.name} className="flex items-center justify-between text-xs">
                    <span className="flex items-center gap-1.5 truncate">
                      <span className="w-2 h-2 rounded-full shrink-0" style={{ background: CAT_COLORS[i % CAT_COLORS.length] }} />
                      {c.name}
                    </span>
                    <span style={{ fontFamily: "ui-monospace, monospace" }}>{brl(c.value)}</span>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>

        <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
          <h3 className="text-sm font-bold mb-3" style={{ fontFamily: "Georgia, serif" }}>
            Últimos 6 meses
          </h3>
          <div style={{ width: "100%", height: 160 }}>
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={chartData}>
                <CartesianGrid strokeDasharray="3 3" stroke={LINE} vertical={false} />
                <XAxis dataKey="mes" tick={{ fontSize: 11, fill: TEXT_DIM }} axisLine={{ stroke: LINE }} tickLine={false} />
                <YAxis tick={{ fontSize: 10, fill: TEXT_DIM }} axisLine={false} tickLine={false} width={40} />
                <Tooltip formatter={(v) => brl(Number(v))} />
                <Bar dataKey="gasto" fill={INK} radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>
    </div>
  );
}
