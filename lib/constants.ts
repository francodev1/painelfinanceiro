export const CATEGORIES = [
  "Moradia", "Alimentação", "Transporte", "Saúde", "Educação", "Lazer",
  "Cartão de Crédito", "Dívidas/Empréstimos", "Assinaturas", "Cuidado Pessoal", "Filhos/Pets", "Outros",
];

export const PAYMENTS = ["Dinheiro", "Pix", "Débito", "Crédito", "Boleto", "Transferência"];

export const TYPES = ["Fixo", "Variável"] as const;

export const DEBT_STATUS = ["Em dia", "Atrasada", "Negativado SPC/Serasa", "Negociando", "Quitada"] as const;

export const PRIORITY = ["Alta", "Média", "Baixa"] as const;

export const CAT_COLORS = [
  "#16302B", "#4C7A5D", "#B8862E", "#C4432B", "#7A6A8A", "#3E6B8A",
  "#8A7A4C", "#9B4B3E", "#5A7A6E", "#A67A9A", "#6E5A3E", "#7A7A7A",
];

export const INK = "#16302B";
export const PAPER = "#F7F3EA";
export const PAPER_DIM = "#EFE9DA";
export const OK = "#4C7A5D";
export const OK_BG = "#E7EFE4";
export const ALERT = "#C4432B";
export const ALERT_BG = "#F7E4DF";
export const GOLD = "#B8862E";
export const GOLD_BG = "#F3E9D2";
export const TEXT = "#3A362C";
export const TEXT_DIM = "#8A8371";
export const LINE = "#DDD4BE";

export const serif = { fontFamily: "Georgia, 'Iowan Old Style', serif" };
export const mono = { fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace", fontVariantNumeric: "tabular-nums" as const };

export const inputStyle = { background: PAPER, border: `1px solid ${LINE}`, color: TEXT };
