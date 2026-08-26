"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

export function LoginForm() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [status, setStatus] = useState<"idle" | "loading" | "error">("idle");
  const [errorMsg, setErrorMsg] = useState("");

  const signIn = async (e: React.FormEvent) => {
    e.preventDefault();
    setStatus("loading");
    setErrorMsg("");

    const supabase = createClient();
    const { error } = await supabase.auth.signInWithPassword({ email, password });

    if (error) {
      setStatus("error");
      setErrorMsg(error.message === "Invalid login credentials" ? "E-mail ou senha incorretos." : error.message);
      return;
    }

    router.push("/");
    router.refresh();
  };

  return (
    <form onSubmit={signIn} className="flex flex-col gap-3">
      <label className="flex flex-col gap-1 text-sm">
        <span className="text-xs uppercase tracking-wide" style={{ color: "#8A8371" }}>
          Usuário
        </span>
        <input
          type="email"
          required
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          placeholder="voce@exemplo.com"
          className="px-3 py-2 rounded-md text-sm"
          style={{ background: "#F7F3EA", border: "1px solid #DDD4BE", color: "#3A362C" }}
        />
      </label>
      <label className="flex flex-col gap-1 text-sm">
        <span className="text-xs uppercase tracking-wide" style={{ color: "#8A8371" }}>
          Senha
        </span>
        <input
          type="password"
          required
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          placeholder="••••••••"
          className="px-3 py-2 rounded-md text-sm"
          style={{ background: "#F7F3EA", border: "1px solid #DDD4BE", color: "#3A362C" }}
        />
      </label>
      {status === "error" && (
        <p className="text-xs" style={{ color: "#C4432B" }}>
          {errorMsg}
        </p>
      )}
      <button
        type="submit"
        disabled={status === "loading"}
        className="px-3 py-2 rounded-md text-sm font-semibold disabled:opacity-60"
        style={{ background: "#16302B", color: "#F7F3EA" }}
      >
        {status === "loading" ? "Entrando..." : "Entrar"}
      </button>
    </form>
  );
}
