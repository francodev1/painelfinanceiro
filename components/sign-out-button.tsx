"use client";

import { LogOut } from "lucide-react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

export function SignOutButton({ compact }: { compact?: boolean }) {
  const router = useRouter();

  const signOut = async () => {
    const supabase = createClient();
    await supabase.auth.signOut();
    router.push("/login");
    router.refresh();
  };

  if (compact) {
    return (
      <button
        onClick={signOut}
        className="flex flex-col items-center justify-center gap-0.5 flex-1 py-1.5"
        style={{ color: "#F0A98F" }}
      >
        <LogOut size={18} />
        <span className="text-[10px] font-medium">Sair</span>
      </button>
    );
  }

  return (
    <button
      onClick={signOut}
      className="flex items-center gap-2 px-3 py-2 rounded-lg text-sm font-semibold transition-colors w-full"
      style={{ color: "#F0A98F" }}
    >
      <LogOut size={16} />
      Sair
    </button>
  );
}
