import { getHousehold } from "@/lib/household";
import { createClient } from "@/lib/supabase/server";
import { currentMonth, isValidMonth } from "@/lib/format";
import { CartoesClient } from "@/components/cartoes/cartoes-client";

export default async function CartoesPage({
  searchParams,
}: {
  searchParams: { mes?: string };
}) {
  const { householdId } = await getHousehold();
  const supabase = createClient();
  const mes = isValidMonth(searchParams.mes) ? searchParams.mes : currentMonth();

  const [{ data: cards }, { data: invoices }] = await Promise.all([
    supabase.from("cards").select("*").eq("household_id", householdId).order("name"),
    supabase
      .from("card_invoices")
      .select("card_id, invoice")
      .eq("household_id", householdId)
      .eq("month", mes),
  ]);

  const invoiceByCard = new Map((invoices ?? []).map((i) => [i.card_id, Number(i.invoice) || 0]));
  const cardsWithInvoice = (cards ?? []).map((c) => ({
    ...c,
    invoice: invoiceByCard.get(c.id) ?? 0,
  }));

  return <CartoesClient key={mes} householdId={householdId} mes={mes} cards={cardsWithInvoice} />;
}
