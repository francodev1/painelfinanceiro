"use client";

import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";
import { motion } from "motion/react";
import { NAV_ITEMS } from "@/components/nav-items";

export function BottomNav() {
  const pathname = usePathname();
  const searchParams = useSearchParams();
  const mes = searchParams.get("mes");

  return (
    <nav
      className="sm:hidden fixed bottom-0 left-0 right-0 flex items-stretch z-20"
      style={{ background: "#16302B", borderTop: "1px solid #0F241F" }}
    >
      {NAV_ITEMS.map((item) => {
        const active = pathname === item.href;
        const Icon = item.icon;
        return (
          <Link
            key={item.href}
            href={mes ? `${item.href}?mes=${mes}` : item.href}
            className="relative flex flex-col items-center justify-center gap-0.5 flex-1 py-2 active:scale-95 transition-transform duration-100"
            style={{ color: active ? "#B8862E" : "#C7D6CF" }}
          >
            <motion.div animate={{ scale: active ? 1.1 : 1 }} transition={{ type: "spring", duration: 0.35, bounce: 0.25 }}>
              <Icon size={20} />
            </motion.div>
            <span className="text-[10px] font-medium leading-none text-center px-0.5 transition-colors duration-150">
              {item.label}
            </span>
            {active && (
              <motion.div
                layoutId="bottom-nav-dot"
                className="absolute bottom-0.5 w-1 h-1 rounded-full"
                style={{ background: "#B8862E" }}
                transition={{ type: "spring", duration: 0.4, bounce: 0.15 }}
              />
            )}
          </Link>
        );
      })}
    </nav>
  );
}
