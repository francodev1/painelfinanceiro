import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { CreateHouseholdForm } from "@/app/onboarding/create-household-form";

export default async function OnboardingPage() {
  const supabase = createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect("/login");
  }

  const { count: membershipCount } = await supabase
    .from("household_members")
    .select("household_id", { count: "exact", head: true })
    .eq("user_id", user.id);

  if (membershipCount) {
    redirect("/");
  }

  return (
    <div
      className="w-full min-h-dvh flex items-center justify-center px-4"
      style={{ background: "#F7F3EA", color: "#3A362C" }}
    >
      <div
        className="w-full max-w-sm rounded-xl p-6"
        style={{ background: "white", border: "1px solid #DDD4BE" }}
      >
        <h1 className="text-xl font-bold mb-1" style={{ fontFamily: "Georgia, serif" }}>
          Vamos criar sua família
        </h1>
        <p className="text-sm mb-6" style={{ color: "#8A8371" }}>
          Dê um nome para a sua família. Esse painel é o mesmo pra quem
          entrar com este login.
        </p>
        <CreateHouseholdForm />
      </div>
    </div>
  );
}
