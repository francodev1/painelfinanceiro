import { LayoutGrid, Receipt, Repeat, CreditCard, Landmark, type LucideIcon } from "lucide-react";

export interface NavItem {
  href: string;
  label: string;
  icon: LucideIcon;
}

export const NAV_ITEMS: NavItem[] = [
  { href: "/", label: "Visão Geral", icon: LayoutGrid },
  { href: "/lancamentos", label: "Lançamentos", icon: Receipt },
  { href: "/custos-fixos", label: "Custos Fixos", icon: Repeat },
  { href: "/cartoes", label: "Cartões", icon: CreditCard },
  { href: "/dividas", label: "Dívidas", icon: Landmark },
];
