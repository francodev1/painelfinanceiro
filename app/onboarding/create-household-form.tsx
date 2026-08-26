"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

export function CreateHouseholdForm() {
  const router = useRouter();
  const [name, setName] = useState("");
  const [loading, setLoading] = useState(false);
  const [errorMsg, setErrorMsg] = useState("");

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;
    setLoading(true);
    setErrorMsg("");

    const supabase = createClient();
    const {
      data: { user },
    } = await supabase.auth.getUser();

    if (!user) {
      router.push("/login");
      return;
    }

    const householdId = crypto.randomUUID();
    const { error: householdError } = await supabase
      .from("households")
      .insert({ id: householdId, name: name.trim() });

    if (householdError) {
      setErrorMsg(householdError.message);
      setLoading(false);
      return;
    }

    const { error: memberError } = await supabase
      .from("household_members")
      .insert({ household_id: householdId, user_id: user.id, role: "owner" });

    if (memberError) {
      setErrorMsg(memberError.message);
      setLoading(false);
      return;
    }

    router.push("/");
    router.refresh();
  };

  return (
    <form onSubmit={submit} className="flex flex-col gap-3">
      <label className="flex flex-col gap-1 text-sm">
        <span className="text-xs uppercase tracking-wide" style={{ color: "#8A8371" }}>
          Nome da família
        </span>
        <input
          type="text"
          required
          value={name}
          onChange={(e) => setName(e.target.value)}
          placeholder="Ex: Família Franco"
          className="px-3 py-2 rounded-md text-sm"
          style={{ background: "#F7F3EA", border: "1px solid #DDD4BE", color: "#3A362C" }}
        />
      </label>
      {errorMsg && (
        <p className="text-xs" style={{ color: "#C4432B" }}>
          {errorMsg}
        </p>
      )}
      <button
        type="submit"
        disabled={loading}
        className="px-3 py-2 rounded-md text-sm font-semibold disabled:opacity-60"
        style={{ background: "#16302B", color: "#F7F3EA" }}
      >
        {loading ? "Criando..." : "Criar família"}
      </button>
    </form>
  );
}
