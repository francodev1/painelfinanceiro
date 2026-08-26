import { getHousehold } from "@/lib/household";
import { createClient } from "@/lib/supabase/server";
import { currentMonth, isValidMonth, shiftMonth } from "@/lib/format";
import { LancamentosClient } from "@/components/lancamentos/lancamentos-client";

export default async function LancamentosPage({
  searchParams,
}: {
  searchParams: { mes?: string };
}) {
  const { householdId, userId } = await getHousehold();
  const supabase = createClient();
  const mes = isValidMonth(searchParams.mes) ? searchParams.mes : currentMonth();

  const { data: transactions } = await supabase
    .from("transactions")
    .select("*")
    .eq("household_id", householdId)
    .gte("date", `${mes}-01`)
    .lt("date", `${shiftMonth(mes, 1)}-01`)
    .order("date", { ascending: false });

  return (
    <LancamentosClient
      householdId={householdId}
      userId={userId}
      mes={mes}
      transactions={transactions ?? []}
    />
  );
}
