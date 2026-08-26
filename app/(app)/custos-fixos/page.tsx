import { getHousehold } from "@/lib/household";
import { createClient } from "@/lib/supabase/server";
import { currentMonth, isValidMonth } from "@/lib/format";
import { CustosFixosClient } from "@/components/custos-fixos/custos-fixos-client";

export default async function CustosFixosPage({
  searchParams,
}: {
  searchParams: { mes?: string };
}) {
  const { householdId, userId } = await getHousehold();
  const supabase = createClient();
  const mes = isValidMonth(searchParams.mes) ? searchParams.mes : currentMonth();

  const { data: fixedCosts } = await supabase
    .from("fixed_costs")
    .select("*")
    .eq("household_id", householdId)
    .order("name");

  return (
    <CustosFixosClient
      householdId={householdId}
      userId={userId}
      mes={mes}
      fixedCosts={fixedCosts ?? []}
    />
  );
}
