"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Plus, Trash2 } from "lucide-react";
import { motion, AnimatePresence } from "motion/react";
import { createClient } from "@/lib/supabase/client";
import { brl } from "@/lib/format";
import { CATEGORIES, PAYMENTS, TYPES, LINE, TEXT_DIM, INK, PAPER, OK, OK_BG, ALERT, PAPER_DIM, inputStyle } from "@/lib/constants";
import { Field } from "@/components/field";
import type { Database } from "@/lib/supabase/types";

type Transaction = Database["public"]["Tables"]["transactions"]["Row"];

export function LancamentosClient({
  householdId,
  userId,
  mes,
  transactions,
}: {
  householdId: string;
  userId: string;
  mes: string;
  transactions: Transaction[];
}) {
  const router = useRouter();
  const [form, setForm] = useState({
    date: `${mes}-01`,
    description: "",
    category: CATEGORIES[0],
    payment_method: PAYMENTS[0],
    type: TYPES[1] as (typeof TYPES)[number],
    value: "",
  });
  const [saving, setSaving] = useState(false);

  const add = async () => {
    if (!form.description || !form.value) return;
    setSaving(true);
    const supabase = createClient();
    await supabase.from("transactions").insert({
      household_id: householdId,
      created_by: userId,
      date: form.date,
      description: form.description,
      category: form.category,
      payment_method: form.payment_method,
      type: form.type,
      value: Number(form.value),
      paid: false,
    });
    setForm({ ...form, description: "", value: "" });
    setSaving(false);
    router.refresh();
  };

  const remove = async (id: string) => {
    const supabase = createClient();
    await supabase.from("transactions").delete().eq("id", id);
    router.refresh();
  };

  const togglePaid = async (t: Transaction) => {
    const supabase = createClient();
    await supabase.from("transactions").update({ paid: !t.paid }).eq("id", t.id);
    router.refresh();
  };

  return (
    <div className="flex flex-col gap-4">
      <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <h3 className="text-sm font-bold mb-3" style={{ fontFamily: "Georgia, serif" }}>
          Novo lançamento
        </h3>
        <div className="grid grid-cols-2 sm:grid-cols-6 gap-2">
          <Field label="Data">
            <input
              type="date"
              value={form.date}
              onChange={(e) => setForm({ ...form, date: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full min-w-0"
              style={inputStyle}
            />
          </Field>
          <Field label="Descrição">
            <input
              type="text"
              value={form.description}
              placeholder="Ex: mercado"
              onChange={(e) => setForm({ ...form, description: e.target.value })}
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
          <Field label="Pagamento">
            <select
              value={form.payment_method}
              onChange={(e) => setForm({ ...form, payment_method: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            >
              {PAYMENTS.map((c) => (
                <option key={c}>{c}</option>
              ))}
            </select>
          </Field>
          <Field label="Tipo">
            <select
              value={form.type}
              onChange={(e) => setForm({ ...form, type: e.target.value as (typeof TYPES)[number] })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            >
              {TYPES.map((c) => (
                <option key={c}>{c}</option>
              ))}
            </select>
          </Field>
          <Field label="Valor">
            <div className="flex gap-1">
              <input
                type="number"
                value={form.value}
                placeholder="0,00"
                onChange={(e) => setForm({ ...form, value: e.target.value })}
                className="px-2 py-1.5 rounded-md text-sm w-full"
                style={inputStyle}
              />
              <button
                onClick={add}
                disabled={saving}
                className="px-2 rounded-md shrink-0 disabled:opacity-60"
                style={{ background: INK, color: PAPER }}
              >
                <Plus size={16} />
              </button>
            </div>
          </Field>
        </div>
      </div>

      <div className="rounded-xl overflow-hidden" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <div
          className="grid grid-cols-[auto,1fr,auto,auto,auto] sm:grid-cols-[90px,1fr,140px,110px,auto,auto] gap-2 px-4 py-2 text-xs uppercase tracking-wide font-semibold"
          style={{ color: TEXT_DIM, borderBottom: `1px solid ${LINE}` }}
        >
          <span>Data</span>
          <span>Descrição</span>
          <span className="hidden sm:block">Categoria</span>
          <span className="hidden sm:block text-right">Valor</span>
          <span>Pago</span>
          <span></span>
        </div>
        {transactions.length === 0 && (
          <p className="animate-fade-in text-sm text-center py-8" style={{ color: TEXT_DIM }}>
            Nenhum lançamento neste mês.
          </p>
        )}
        <AnimatePresence initial={false}>
          {transactions.map((t) => (
            <motion.div
              key={t.id}
              layout
              initial={{ opacity: 0, transform: "translateY(-6px)" }}
              animate={{ opacity: 1, transform: "translateY(0px)" }}
              exit={{ opacity: 0, transform: "translateX(12px)" }}
              transition={{ duration: 0.18, ease: [0.23, 1, 0.32, 1] }}
              className="grid grid-cols-[auto,1fr,auto,auto,auto] sm:grid-cols-[90px,1fr,140px,110px,auto,auto] gap-2 px-4 py-2.5 items-center text-sm"
              style={{ borderBottom: `1px solid ${LINE}` }}
            >
              <span style={{ fontFamily: "ui-monospace, monospace", color: TEXT_DIM }} className="text-xs">
                {t.date.slice(8, 10)}/{t.date.slice(5, 7)}
              </span>
              <span className="truncate">
                {t.description}
                <span
                  className="sm:hidden flex items-center gap-1.5 text-xs"
                  style={{ color: TEXT_DIM }}
                >
                  {t.category}
                  <span
                    className="font-semibold"
                    style={{ fontFamily: "ui-monospace, monospace", color: TEXT_DIM }}
                  >
                    · {brl(t.value)}
                  </span>
                </span>
              </span>
              <span className="hidden sm:block text-xs" style={{ color: TEXT_DIM }}>
                {t.category}
              </span>
              <span
                className="hidden sm:block text-right font-semibold"
                style={{ fontFamily: "ui-monospace, monospace" }}
              >
                {brl(t.value)}
              </span>
              <button
                onClick={() => togglePaid(t)}
                className="w-5 h-5 rounded-full flex items-center justify-center transition-colors duration-150"
                style={{ background: t.paid ? OK_BG : PAPER_DIM, border: `1px solid ${t.paid ? OK : LINE}` }}
              >
                <AnimatePresence>
                  {t.paid && (
                    <motion.div
                      initial={{ opacity: 0, transform: "scale(0.5)" }}
                      animate={{ opacity: 1, transform: "scale(1)" }}
                      exit={{ opacity: 0, transform: "scale(0.5)" }}
                      transition={{ type: "spring", duration: 0.3, bounce: 0.4 }}
                      className="w-2.5 h-2.5 rounded-full"
                      style={{ background: OK }}
                    />
                  )}
                </AnimatePresence>
              </button>
              <button onClick={() => remove(t.id)} className="p-1 rounded-md hover:opacity-60" style={{ color: ALERT }}>
                <Trash2 size={14} />
              </button>
            </motion.div>
          ))}
        </AnimatePresence>
      </div>
    </div>
  );
}
