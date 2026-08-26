import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function getHousehold() {
  const supabase = createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect("/login");
  }

  const { data: membership } = await supabase
    .from("household_members")
    .select("household_id, households ( name )")
    .eq("user_id", user.id)
    .maybeSingle();

  if (!membership) {
    redirect("/onboarding");
  }

  const householdName =
    (membership.households as unknown as { name: string } | null)?.name ?? "";

  return {
    householdId: membership.household_id,
    householdName,
    userId: user.id,
  };
}
