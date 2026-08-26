"use client";

import { ChevronLeft, ChevronRight } from "lucide-react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { monthLabel, shiftMonth, currentMonth, isValidMonth } from "@/lib/format";

export function MonthSwitcher() {
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();

  const mesParam = searchParams.get("mes") ?? undefined;
  const mes = isValidMonth(mesParam) ? mesParam : currentMonth();

  const go = (delta: number) => {
    const next = shiftMonth(mes, delta);
    const params = new URLSearchParams(searchParams.toString());
    params.set("mes", next);
    router.push(`${pathname}?${params.toString()}`);
  };

  return (
    <div
      className="flex items-center gap-1 rounded-lg px-1 py-1 shrink-0"
      style={{ background: "#EFE9DA", border: "1px solid #DDD4BE" }}
    >
      <button onClick={() => go(-1)} className="p-1.5 rounded-md hover:opacity-70" aria-label="Mês anterior">
        <ChevronLeft size={16} />
      </button>
      <span
        className="text-sm font-semibold px-1 min-w-[110px] text-center"
        style={{ fontFamily: "Georgia, serif" }}
      >
        {monthLabel(mes)}
      </span>
      <button onClick={() => go(1)} className="p-1.5 rounded-md hover:opacity-70" aria-label="Próximo mês">
        <ChevronRight size={16} />
      </button>
    </div>
  );
}
