"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Plus, Trash2, ShieldAlert } from "lucide-react";
import { motion, AnimatePresence } from "motion/react";
import { createClient } from "@/lib/supabase/client";
import { brl } from "@/lib/format";
import { DEBT_STATUS, PRIORITY, LINE, TEXT_DIM, INK, PAPER, ALERT, ALERT_BG, GOLD, GOLD_BG, PAPER_DIM, inputStyle } from "@/lib/constants";
import { Field } from "@/components/field";
import type { Database } from "@/lib/supabase/types";

type Debt = Database["public"]["Tables"]["debts"]["Row"];

const emptyForm = {
  creditor: "",
  original_value: "",
  current_value: "",
  installments: "",
  installment_value: "",
  due_date: "",
  status: DEBT_STATUS[0] as (typeof DEBT_STATUS)[number],
  priority: PRIORITY[1] as (typeof PRIORITY)[number],
};

export function DividasClient({ householdId, debts }: { householdId: string; debts: Debt[] }) {
  const router = useRouter();
  const [form, setForm] = useState(emptyForm);
  const [saving, setSaving] = useState(false);

  const total = debts.reduce((s, d) => s + Number(d.current_value || 0), 0);

  const add = async () => {
    if (!form.creditor) return;
    setSaving(true);
    const supabase = createClient();
    await supabase.from("debts").insert({
      household_id: householdId,
      creditor: form.creditor,
      original_value: Number(form.original_value) || 0,
      current_value: Number(form.current_value) || 0,
      installments: Number(form.installments) || 0,
      installment_value: Number(form.installment_value) || 0,
      due_date: form.due_date || null,
      status: form.status,
      priority: form.priority,
    });
    setForm(emptyForm);
    setSaving(false);
    router.refresh();
  };

  const remove = async (id: string) => {
    const supabase = createClient();
    await supabase.from("debts").delete().eq("id", id);
    router.refresh();
  };

  return (
    <div className="flex flex-col gap-4">
      <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <h3 className="text-sm font-bold mb-3" style={{ fontFamily: "Georgia, serif" }}>
          Nova dívida
        </h3>
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-2 mb-2">
          <Field label="Credor">
            <input
              value={form.creditor}
              onChange={(e) => setForm({ ...form, creditor: e.target.value })}
              placeholder="Ex: Cartão XPTO"
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Valor original">
            <input
              type="number"
              value={form.original_value}
              onChange={(e) => setForm({ ...form, original_value: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Valor atual em aberto">
            <input
              type="number"
              value={form.current_value}
              onChange={(e) => setForm({ ...form, current_value: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Vencimento">
            <input
              type="date"
              value={form.due_date}
              onChange={(e) => setForm({ ...form, due_date: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full min-w-0"
              style={inputStyle}
            />
          </Field>
        </div>
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
          <Field label="Status">
            <select
              value={form.status}
              onChange={(e) => setForm({ ...form, status: e.target.value as (typeof DEBT_STATUS)[number] })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            >
              {DEBT_STATUS.map((s) => (
                <option key={s}>{s}</option>
              ))}
            </select>
          </Field>
          <Field label="Prioridade">
            <select
              value={form.priority}
              onChange={(e) => setForm({ ...form, priority: e.target.value as (typeof PRIORITY)[number] })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            >
              {PRIORITY.map((s) => (
                <option key={s}>{s}</option>
              ))}
            </select>
          </Field>
          <div className="col-span-2 flex items-end">
            <button
              onClick={add}
              disabled={saving}
              className="w-full px-3 py-1.5 rounded-md text-sm font-semibold flex items-center justify-center gap-1 disabled:opacity-60"
              style={{ background: INK, color: PAPER }}
            >
              <Plus size={14} /> Adicionar dívida
            </button>
          </div>
        </div>
      </div>

      <div className="flex items-center justify-between px-1">
        <span className="text-sm font-semibold" style={{ fontFamily: "Georgia, serif" }}>
          Total em aberto
        </span>
        <span className="text-lg font-bold" style={{ fontFamily: "ui-monospace, monospace", color: ALERT }}>
          {brl(total)}
        </span>
      </div>

      <div className="flex flex-col gap-2">
        <AnimatePresence initial={false}>
        {debts.map((d) => {
          const isNeg = d.status === "Negativado SPC/Serasa";
          return (
            <motion.div
              key={d.id}
              layout
              initial={{ opacity: 0, transform: "translateY(8px) scale(0.98)" }}
              animate={{ opacity: 1, transform: "translateY(0px) scale(1)" }}
              exit={{ opacity: 0, transform: "scale(0.96)" }}
              transition={{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }}
              className="rounded-xl p-4 flex items-center gap-3 transition-colors duration-150"
              style={{ background: isNeg ? ALERT_BG : "white", border: `1px solid ${isNeg ? ALERT : LINE}` }}
            >
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-2">
                  <span className="font-bold truncate" style={{ fontFamily: "Georgia, serif" }}>
                    {d.creditor}
                  </span>
                  <span
                    className="text-[10px] px-1.5 py-0.5 rounded-full font-semibold shrink-0"
                    style={{
                      background: d.priority === "Alta" ? ALERT : d.priority === "Média" ? GOLD_BG : PAPER_DIM,
                      color: d.priority === "Alta" ? "white" : d.priority === "Média" ? GOLD : TEXT_DIM,
                    }}
                  >
                    {d.priority}
                  </span>
                </div>
                <div className="text-xs mt-0.5" style={{ color: isNeg ? ALERT : TEXT_DIM }}>
                  {isNeg && <ShieldAlert size={11} className="inline mr-1 -mt-0.5" />}
                  {d.status} {d.due_date && `· vence ${d.due_date.slice(8, 10)}/${d.due_date.slice(5, 7)}`}
                </div>
              </div>
              <div className="text-right shrink-0">
                <div className="font-bold" style={{ fontFamily: "ui-monospace, monospace", color: isNeg ? ALERT : undefined }}>
                  {brl(d.current_value)}
                </div>
                {d.original_value > 0 && (
                  <div className="text-[11px]" style={{ fontFamily: "ui-monospace, monospace", color: TEXT_DIM }}>
                    orig. {brl(d.original_value)}
                  </div>
                )}
              </div>
              <button onClick={() => remove(d.id)} className="p-1 rounded-md hover:opacity-60 shrink-0" style={{ color: TEXT_DIM }}>
                <Trash2 size={14} />
              </button>
            </motion.div>
          );
        })}
        </AnimatePresence>
        {debts.length === 0 && (
          <p className="animate-fade-in text-sm text-center py-6" style={{ color: TEXT_DIM }}>
            Nenhuma dívida cadastrada.
          </p>
        )}
      </div>
    </div>
  );
}
