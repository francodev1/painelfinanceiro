import { ShieldAlert } from "lucide-react";
import { Sidebar } from "@/components/sidebar";
import { BottomNav } from "@/components/bottom-nav";
import { MonthSwitcher } from "@/components/month-switcher";
import { PageTransition } from "@/components/page-transition";
import { getHousehold } from "@/lib/household";
import { createClient } from "@/lib/supabase/server";

export default async function AppLayout({ children }: { children: React.ReactNode }) {
  const { householdId, householdName } = await getHousehold();
  const supabase = createClient();

  const { count: negativadoCount } = await supabase
    .from("debts")
    .select("id", { count: "exact", head: true })
    .eq("household_id", householdId)
    .eq("status", "Negativado SPC/Serasa");

  return (
    <div className="w-full min-h-dvh" style={{ background: "#F7F3EA", color: "#3A362C" }}>
      <Sidebar householdName={householdName} />

      <div className="sm:pl-56">
        <div className="max-w-4xl mx-auto px-4 py-6 pb-24 sm:pb-10">
          <div className="flex flex-col items-start gap-2 sm:flex-row sm:items-center sm:justify-between mb-1">
            <h1 className="text-xl font-bold sm:hidden" style={{ fontFamily: "Georgia, serif" }}>
              Painel Financeiro
            </h1>
            <div className="hidden sm:block" />
            <MonthSwitcher />
          </div>

          {!!negativadoCount && (
            <div
              className="animate-alert-in flex items-center gap-2 mt-4 px-3 py-2 rounded-lg text-sm font-semibold"
              style={{ background: "#F7E4DF", color: "#C4432B" }}
            >
              <ShieldAlert size={16} /> Tem dívida negativada no SPC/Serasa — veja a aba Dívidas.
            </div>
          )}

          <div className="mt-5">
            <PageTransition>{children}</PageTransition>
          </div>
        </div>
      </div>

      <BottomNav />
    </div>
  );
}
