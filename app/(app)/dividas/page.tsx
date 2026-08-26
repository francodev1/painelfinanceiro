import { getHousehold } from "@/lib/household";
import { createClient } from "@/lib/supabase/server";
import { DividasClient } from "@/components/dividas/dividas-client";

export default async function DividasPage() {
  const { householdId } = await getHousehold();
  const supabase = createClient();

  const { data: debts } = await supabase
    .from("debts")
    .select("*")
    .eq("household_id", householdId);

  const order: Record<string, number> = { Alta: 0, Média: 1, Baixa: 2 };
  const sorted = [...(debts ?? [])].sort((a, b) => order[a.priority] - order[b.priority]);

  return <DividasClient householdId={householdId} debts={sorted} />;
}
