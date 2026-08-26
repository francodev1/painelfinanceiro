import { getHousehold } from "@/lib/household";
import { createClient } from "@/lib/supabase/server";
import { currentMonth, isValidMonth, shiftMonth } from "@/lib/format";
import { VisaoGeralClient } from "@/components/visao-geral/visao-geral-client";

export default async function VisaoGeralPage({
  searchParams,
}: {
  searchParams: { mes?: string };
}) {
  const { householdId } = await getHousehold();
  const supabase = createClient();
  const mes = isValidMonth(searchParams.mes) ? searchParams.mes : currentMonth();

  const startMonth = shiftMonth(mes, -5);
  const rangeStart = `${startMonth}-01`;
  const rangeEnd = `${shiftMonth(mes, 1)}-01`;

  const [{ data: incomeRow }, { data: monthTx }, { data: rangeTx }, { data: cards }, { data: debts }, { data: fixedCosts }] =
    await Promise.all([
      supabase
        .from("monthly_income")
        .select("income")
        .eq("household_id", householdId)
        .eq("month", mes)
        .maybeSingle(),
      supabase
        .from("transactions")
        .select("category, value, description, type")
        .eq("household_id", householdId)
        .gte("date", `${mes}-01`)
        .lt("date", `${shiftMonth(mes, 1)}-01`),
      supabase
        .from("transactions")
        .select("date, value")
        .eq("household_id", householdId)
        .gte("date", rangeStart)
        .lt("date", rangeEnd),
      supabase
        .from("card_invoices")
        .select("invoice")
        .eq("household_id", householdId)
        .eq("month", mes),
      supabase.from("debts").select("current_value").eq("household_id", householdId),
      supabase.from("fixed_costs").select("name, category, value").eq("household_id", householdId).eq("active", true),
    ]);

  const income = incomeRow?.income ?? 0;

  // Custos fixos ativos que ainda não viraram lançamento neste mês entram
  // no cálculo automaticamente, pra não depender do usuário lembrar de
  // clicar em "Gerar lançamentos do mês" pra o painel bater.
  const generatedFixedNames = new Set(
    (monthTx ?? []).filter((t) => t.type === "Fixo").map((t) => t.description)
  );
  const pendingFixedCosts = (fixedCosts ?? []).filter((c) => !generatedFixedNames.has(c.name));

  const byCategoryMap = new Map<string, number>();
  (monthTx ?? []).forEach((t) => {
    byCategoryMap.set(t.category, (byCategoryMap.get(t.category) ?? 0) + Number(t.value || 0));
  });
  pendingFixedCosts.forEach((c) => {
    byCategoryMap.set(c.category, (byCategoryMap.get(c.category) ?? 0) + Number(c.value || 0));
  });
  const byCategory = Array.from(byCategoryMap.entries())
    .map(([name, value]) => ({ name, value }))
    .sort((a, b) => b.value - a.value);

  const totalSpent =
    (monthTx ?? []).reduce((s, t) => s + Number(t.value || 0), 0) +
    pendingFixedCosts.reduce((s, c) => s + Number(c.value || 0), 0);
  const totalInvoices = (cards ?? []).reduce((s, c) => s + Number(c.invoice || 0), 0);
  const totalDebts = (debts ?? []).reduce((s, d) => s + Number(d.current_value || 0), 0);

  const months: string[] = [];
  let m = mes;
  for (let i = 0; i < 6; i++) {
    months.unshift(m);
    m = shiftMonth(m, -1);
  }
  const last6 = months.map((ym) => ({
    mes: ym,
    gasto: (rangeTx ?? [])
      .filter((t) => t.date.startsWith(ym))
      .reduce((s, t) => s + Number(t.value || 0), 0),
  }));

  return (
    <VisaoGeralClient
      key={mes}
      householdId={householdId}
      mes={mes}
      income={income}
      totalSpent={totalSpent}
      totalInvoices={totalInvoices}
      totalDebts={totalDebts}
      byCategory={byCategory}
      last6={last6}
    />
  );
}
