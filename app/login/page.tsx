import { LoginForm } from "@/app/login/login-form";

export default function LoginPage() {
  return (
    <div
      className="w-full min-h-dvh flex items-center justify-center px-4"
      style={{ background: "#F7F3EA", color: "#3A362C" }}
    >
      <div
        className="w-full max-w-sm rounded-xl p-6"
        style={{ background: "white", border: "1px solid #DDD4BE" }}
      >
        <h1 className="text-2xl font-bold mb-1" style={{ fontFamily: "Georgia, serif" }}>
          Painel Financeiro
        </h1>
        <p className="text-sm mb-6" style={{ color: "#8A8371" }}>
          Controle da família, mês a mês.
        </p>

        <LoginForm />
      </div>
    </div>
  );
}
