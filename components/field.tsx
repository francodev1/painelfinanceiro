import { TEXT_DIM } from "@/lib/constants";

export function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <label className="flex flex-col gap-1 text-sm min-w-0">
      <span style={{ color: TEXT_DIM }} className="text-xs uppercase tracking-wide">
        {label}
      </span>
      {children}
    </label>
  );
}
