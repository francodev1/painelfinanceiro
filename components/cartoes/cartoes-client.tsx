"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { Plus, X, CreditCard } from "lucide-react";
import { motion, AnimatePresence } from "motion/react";
import { createClient } from "@/lib/supabase/client";
import { brl } from "@/lib/format";
import { LINE, TEXT_DIM, INK, PAPER, GOLD, ALERT, OK, PAPER_DIM, inputStyle } from "@/lib/constants";
import { Field } from "@/components/field";
import type { Database } from "@/lib/supabase/types";

type Card = Database["public"]["Tables"]["cards"]["Row"];

export function CartoesClient({
  householdId,
  mes,
  cards,
}: {
  householdId: string;
  mes: string;
  cards: Card[];
}) {
  const router = useRouter();
  const [form, setForm] = useState({ name: "", credit_limit: "", invoice: "", due_day: "" });
  const [saving, setSaving] = useState(false);
  const [invoiceInputs, setInvoiceInputs] = useState<Record<string, string>>(
    () => Object.fromEntries(cards.map((c) => [c.id, String(c.invoice || "")]))
  );

  const add = async () => {
    if (!form.name) return;
    setSaving(true);
    const supabase = createClient();
    const { data: card } = await supabase
      .from("cards")
      .insert({
        household_id: householdId,
        name: form.name,
        credit_limit: Number(form.credit_limit) || 0,
        due_day: form.due_day ? Number(form.due_day) : null,
      })
      .select("id")
      .single();

    if (card) {
      await supabase.from("card_invoices").upsert(
        { card_id: card.id, household_id: householdId, month: mes, invoice: Number(form.invoice) || 0 },
        { onConflict: "card_id,month" }
      );
    }

    setForm({ name: "", credit_limit: "", invoice: "", due_day: "" });
    setSaving(false);
    router.refresh();
  };

  const remove = async (id: string) => {
    const supabase = createClient();
    await supabase.from("cards").delete().eq("id", id);
    router.refresh();
  };

  const saveInvoice = async (cardId: string) => {
    const value = Number(invoiceInputs[cardId]) || 0;
    const supabase = createClient();
    await supabase
      .from("card_invoices")
      .upsert({ card_id: cardId, household_id: householdId, month: mes, invoice: value }, { onConflict: "card_id,month" });
    router.refresh();
  };

  return (
    <div className="flex flex-col gap-4">
      <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <h3 className="text-sm font-bold mb-3" style={{ fontFamily: "Georgia, serif" }}>
          Novo cartão
        </h3>
        <div className="grid grid-cols-2 sm:grid-cols-5 gap-2">
          <Field label="Cartão">
            <input
              value={form.name}
              onChange={(e) => setForm({ ...form, name: e.target.value })}
              placeholder="Ex: Nubank"
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Limite">
            <input
              type="number"
              value={form.credit_limit}
              onChange={(e) => setForm({ ...form, credit_limit: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Fatura atual">
            <input
              type="number"
              value={form.invoice}
              onChange={(e) => setForm({ ...form, invoice: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full"
              style={inputStyle}
            />
          </Field>
          <Field label="Vencimento (dia)">
            <input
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

      <div className="grid sm:grid-cols-2 gap-3">
        <AnimatePresence initial={false}>
          {cards.map((c) => {
            const pct = c.credit_limit > 0 ? Math.min((c.invoice / c.credit_limit) * 100, 100) : 0;
            const tone = pct > 80 ? ALERT : pct > 50 ? GOLD : OK;
            return (
              <motion.div
                key={c.id}
                layout
                initial={{ opacity: 0, transform: "translateY(8px) scale(0.97)" }}
                animate={{ opacity: 1, transform: "translateY(0px) scale(1)" }}
                exit={{ opacity: 0, transform: "scale(0.95)" }}
                transition={{ duration: 0.2, ease: [0.23, 1, 0.32, 1] }}
                className="rounded-xl p-4 relative"
                style={{ background: "white", border: `1px solid ${LINE}` }}
              >
                <button
                  onClick={() => remove(c.id)}
                  className="absolute top-3 right-3 p-1 rounded-md hover:opacity-60"
                  style={{ color: TEXT_DIM }}
                >
                  <X size={14} />
                </button>
                <div className="flex items-center gap-2 mb-1">
                  <CreditCard size={16} style={{ color: GOLD }} />
                  <span className="font-bold" style={{ fontFamily: "Georgia, serif" }}>
                    {c.name}
                  </span>
                </div>
                <label className="flex flex-col gap-0.5 mb-1">
                  <span className="text-[10px] uppercase tracking-wide" style={{ color: TEXT_DIM }}>
                    Fatura do mês
                  </span>
                  <input
                    type="number"
                    value={invoiceInputs[c.id] ?? ""}
                    onChange={(e) => setInvoiceInputs({ ...invoiceInputs, [c.id]: e.target.value })}
                    onBlur={() => saveInvoice(c.id)}
                    className="text-lg font-bold w-full bg-transparent focus:outline-none"
                    style={{ fontFamily: "ui-monospace, monospace", color: tone }}
                  />
                </label>
                <div className="text-xs mb-2" style={{ color: TEXT_DIM }}>
                  de {brl(c.credit_limit)} de limite · vence dia {c.due_day ?? "—"}
                </div>
                <div className="h-2 rounded-full overflow-hidden" style={{ background: PAPER_DIM }}>
                  <motion.div
                    className="h-full w-full rounded-full origin-left"
                    style={{ background: tone }}
                    animate={{ transform: `scaleX(${pct / 100})` }}
                    transition={{ duration: 0.5, ease: [0.23, 1, 0.32, 1] }}
                  />
                </div>
              </motion.div>
            );
          })}
        </AnimatePresence>
        {cards.length === 0 && (
          <p className="animate-fade-in text-sm text-center py-6 sm:col-span-2" style={{ color: TEXT_DIM }}>
            Nenhum cartão cadastrado.
          </p>
        )}
      </div>
    </div>
  );
}
