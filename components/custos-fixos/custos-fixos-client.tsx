"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Plus, Trash2, Sparkles } from "lucide-react";
import { motion, AnimatePresence } from "motion/react";
import { createClient } from "@/lib/supabase/client";
import { brl, monthLabel, shiftMonth } from "@/lib/format";
import { CATEGORIES, LINE, TEXT_DIM, INK, PAPER, PAPER_DIM, OK, OK_BG, ALERT, inputStyle } from "@/lib/constants";
import { Field } from "@/components/field";
import type { Database } from "@/lib/supabase/types";

type FixedCost = Database["public"]["Tables"]["fixed_costs"]["Row"];

function daysInMonth(mes: string) {
  const [y, m] = mes.split("-").map(Number);
  return new Date(y, m, 0).getDate();
}

export function CustosFixosClient({
  householdId,
  userId,
  mes,
  fixedCosts,
}: {
  householdId: string;
  userId: string;
  mes: string;
  fixedCosts: FixedCost[];
}) {
  const router = useRouter();
  const [form, setForm] = useState({ name: "", category: CATEGORIES[0], value: "", due_day: "" });
  const [saving, setSaving] = useState(false);
  const [generating, setGenerating] = useState(false);
  const [message, setMessage] = useState("");

  const add = async () => {
    if (!form.name || !form.due_day) return;
    setSaving(true);
    const supabase = createClient();
    await supabase.from("fixed_costs").insert({
      household_id: householdId,
      name: form.name,
      category: form.category,
      value: Number(form.value) || 0,
      due_day: Number(form.due_day),
      active: true,
    });
    setForm({ name: "", category: CATEGORIES[0], value: "", due_day: "" });
    setSaving(false);
    router.refresh();
  };

  const remove = async (id: string) => {
    const supabase = createClient();
    await supabase.from("fixed_costs").delete().eq("id", id);
    router.refresh();
  };

  const toggleActive = async (c: FixedCost) => {
    const supabase = createClient();
    await supabase.from("fixed_costs").update({ active: !c.active }).eq("id", c.id);
    router.refresh();
  };

  const generateForMonth = async () => {
    setGenerating(true);
    setMessage("");
    const supabase = createClient();

    const active = fixedCosts.filter((c) => c.active);
    const { data: existing } = await supabase
      .from("transactions")
      .select("description")
      .eq("household_id", householdId)
      .gte("date", `${mes}-01`)
      .lt("date", `${shiftMonth(mes, 1)}-01`)
      .eq("type", "Fixo");

    const existingNames = new Set((existing ?? []).map((t) => t.description));
    const toCreate = active.filter((c) => !existingNames.has(c.name));

    if (toCreate.length === 0) {
      setMessage("Todos os custos fixos ativos já têm lançamento neste mês.");
      setGenerating(false);
      return;
    }

    const maxDay = daysInMonth(mes);
    const rows = toCreate.map((c) => ({
      household_id: householdId,
      created_by: userId,
      date: `${mes}-${String(Math.min(c.due_day, maxDay)).padStart(2, "0")}`,
      description: c.name,
      category: c.category,
      payment_method: "Débito",
      type: "Fixo" as const,
      value: c.value,
      paid: false,
    }));

    await supabase.from("transactions").insert(rows);
    setMessage(`${rows.length} lançamento(s) gerado(s) para ${monthLabel(mes)}.`);
    setGenerating(false);
    router.refresh();
  };

  return (
    <div className="flex flex-col gap-4">
      <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <h3 className="text-sm font-bold mb-3" style={{ fontFamily: "Georgia, serif" }}>
          Novo custo fixo
        </h3>
        <div className="grid grid-cols-2 sm:grid-cols-5 gap-2">
          <Field label="Nome">
            <input
              value={form.name}
              onChange={(e) => setForm({ ...form, name: e.target.value })}
              placeholder="Ex: Internet"
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Categoria">
            <select
              value={form.category}
              onChange={(e) => setForm({ ...form, category: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            >
              {CATEGORIES.map((c) => (
                <option key={c}>{c}</option>
              ))}
            </select>
          </Field>
          <Field label="Valor">
            <input
              type="number"
              value={form.value}
              onChange={(e) => setForm({ ...form, value: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Dia venc.">
            <input
              type="number"
              min={1}
              max={31}
              value={form.due_day}
              onChange={(e) => setForm({ ...form, due_day: e.target.value })}
              placeholder="Ex: 10"
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <div className="flex items-end">
            <button
              onClick={add}
              disabled={saving}
              className="w-full px-3 py-1.5 rounded-md text-sm font-semibold flex items-center justify-center gap-1 disabled:opacity-60"
              style={{ background: INK, color: PAPER }}
            >
              <Plus size={14} /> Adicionar
            </button>
          </div>
        </div>
      </div>

      <div className="flex flex-col sm:flex-row sm:items-center gap-2 justify-between">
        <button
          onClick={generateForMonth}
          disabled={generating}
          className="px-3 py-2 rounded-md text-sm font-semibold flex items-center justify-center gap-1.5 disabled:opacity-60"
          style={{ background: INK, color: PAPER }}
        >
          <Sparkles size={15} /> {generating ? "Gerando..." : `Gerar lançamentos de ${monthLabel(mes)}`}
        </button>
        {message && (
          <p className="text-xs" style={{ color: TEXT_DIM }}>
            {message}
          </p>
        )}
      </div>

      <div className="flex flex-col gap-2">
        <AnimatePresence initial={false}>
          {fixedCosts.map((c) => (
            <motion.div
              key={c.id}
              layout
              initial={{ opacity: 0, transform: "translateY(8px) scale(0.98)" }}
              animate={{ opacity: 1, transform: "translateY(0px) scale(1)" }}
              exit={{ opacity: 0, transform: "scale(0.96)" }}
              transition={{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }}
              className="rounded-xl p-4 flex items-center gap-3 transition-colors duration-150"
              style={{ background: c.active ? "white" : PAPER_DIM, border: `1px solid ${LINE}` }}
            >
              <div className="flex-1 min-w-0">
                <div className="font-bold truncate" style={{ fontFamily: "Georgia, serif" }}>
                  {c.name}
                </div>
                <div className="text-xs" style={{ color: TEXT_DIM }}>
                  {c.category} · vence dia {c.due_day}
                </div>
              </div>
              <div className="font-bold shrink-0" style={{ fontFamily: "ui-monospace, monospace" }}>
                {brl(c.value)}
              </div>
              <button
                onClick={() => toggleActive(c)}
                className="text-xs px-2 py-1 rounded-full font-semibold shrink-0 transition-colors duration-150"
                style={
                  c.active
                    ? { background: OK_BG, color: OK }
                    : { background: PAPER_DIM, color: TEXT_DIM, border: `1px solid ${LINE}` }
                }
              >
                {c.active ? "Ativo" : "Inativo"}
              </button>
              <button onClick={() => remove(c.id)} className="p-1 rounded-md hover:opacity-60 shrink-0" style={{ color: ALERT }}>
                <Trash2 size={14} />
              </button>
            </motion.div>
          ))}
        </AnimatePresence>
        {fixedCosts.length === 0 && (
          <p className="animate-fade-in text-sm text-center py-6" style={{ color: TEXT_DIM }}>
            Nenhum custo fixo cadastrado.
          </p>
        )}
      </div>
    </div>
  );
}
