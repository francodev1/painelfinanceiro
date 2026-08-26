"use client";

import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";
import { motion } from "motion/react";
import { NAV_ITEMS } from "@/components/nav-items";
import { SignOutButton } from "@/components/sign-out-button";

export function Sidebar({ householdName }: { householdName: string }) {
  const pathname = usePathname();
  const searchParams = useSearchParams();
  const mes = searchParams.get("mes");

  return (
    <aside
      className="hidden sm:flex flex-col fixed left-0 top-0 h-screen w-56 px-4 py-6"
      style={{ background: "#16302B", color: "#F7F3EA" }}
    >
      <div className="mb-8 px-2">
        <h1 className="text-xl font-bold" style={{ fontFamily: "Georgia, serif" }}>
          Painel Financeiro
        </h1>
        <p className="text-xs mt-1 truncate" style={{ color: "#9CB3AC" }}>
          {householdName}
        </p>
      </div>

      <nav className="flex flex-col gap-1 flex-1">
        {NAV_ITEMS.map((item) => {
          const active = pathname === item.href;
          const Icon = item.icon;
          return (
            <Link
              key={item.href}
              href={mes ? `${item.href}?mes=${mes}` : item.href}
              className="relative flex items-center gap-3 px-3 py-2.5 rounded-lg text-sm font-semibold"
              style={{ color: active ? "#16302B" : "#C7D6CF" }}
            >
              {active && (
                <motion.div
                  layoutId="sidebar-active-pill"
                  className="absolute inset-0 rounded-lg"
                  style={{ background: "#F7F3EA" }}
                  transition={{ type: "spring", duration: 0.4, bounce: 0.15 }}
                />
              )}
              <Icon size={18} className="relative transition-colors duration-150" />
              <span className="relative transition-colors duration-150">{item.label}</span>
            </Link>
          );
        })}
      </nav>

      <SignOutButton />
    </aside>
  );
}
