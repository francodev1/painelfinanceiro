import React, { useState, useMemo } from "react";
import {
  PieChart, Pie, Cell, ResponsiveContainer, Tooltip, BarChart, Bar, XAxis, YAxis, CartesianGrid,
} from "recharts";
import {
  Plus, Trash2, Wallet, CreditCard, AlertTriangle, TrendingDown, TrendingUp,
  ChevronLeft, ChevronRight, X, LayoutGrid, Receipt, Landmark, ShieldAlert,
} from "lucide-react";

// ---------------------------------------------------------------
// tokens
// ---------------------------------------------------------------
const INK = "#16302B";
const PAPER = "#F7F3EA";
const PAPER_DIM = "#EFE9DA";
const OK = "#4C7A5D";
const OK_BG = "#E7EFE4";
const ALERT = "#C4432B";
const ALERT_BG = "#F7E4DF";
const GOLD = "#B8862E";
const GOLD_BG = "#F3E9D2";
const TEXT = "#3A362C";
const TEXT_DIM = "#8A8371";
const LINE = "#DDD4BE";

const serif = { fontFamily: "Georgia, 'Iowan Old Style', serif" };
const mono = { fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace", fontVariantNumeric: "tabular-nums" };

const CATEGORIES = ["Moradia", "Alimentação", "Transporte", "Saúde", "Educação", "Lazer",
  "Cartão de Crédito", "Dívidas/Empréstimos", "Assinaturas", "Cuidado Pessoal", "Filhos/Pets", "Outros"];
const PAYMENTS = ["Dinheiro", "Pix", "Débito", "Crédito", "Boleto", "Transferência"];
const TYPES = ["Fixo", "Variável"];
const DEBT_STATUS = ["Em dia", "Atrasada", "Negativado SPC/Serasa", "Negociando", "Quitada"];
const PRIORITY = ["Alta", "Média", "Baixa"];

const CAT_COLORS = ["#16302B", "#4C7A5D", "#B8862E", "#C4432B", "#7A6A8A", "#3E6B8A",
  "#8A7A4C", "#9B4B3E", "#5A7A6E", "#A67A9A", "#6E5A3E", "#7A7A7A"];

const brl = (n) => (Number(n) || 0).toLocaleString("pt-BR", { style: "currency", currency: "BRL" });
const uid = () => Math.random().toString(36).slice(2, 10);
const monthLabel = (ym) => {
  const [y, m] = ym.split("-").map(Number);
  const names = ["Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho",
    "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro"];
  return `${names[m - 1]} de ${y}`;
};
const shiftMonth = (ym, delta) => {
  let [y, m] = ym.split("-").map(Number);
  m += delta;
  if (m < 1) { m = 12; y -= 1; }
  if (m > 12) { m = 1; y += 1; }
  return `${y}-${String(m).padStart(2, "0")}`;
};

// ---------------------------------------------------------------
// seed data
// ---------------------------------------------------------------
const seedTransactions = [
  { id: uid(), date: "2026-08-05", desc: "Supermercado do mês", category: "Alimentação", payment: "Pix", type: "Variável", value: 480.5, paid: true },
  { id: uid(), date: "2026-08-03", desc: "Aluguel", category: "Moradia", payment: "Transferência", type: "Fixo", value: 1350, paid: true },
  { id: uid(), date: "2026-08-10", desc: "Fatura cartão Nubank", category: "Cartão de Crédito", payment: "Pix", type: "Fixo", value: 850.3, paid: false },
];
const seedCards = [
  { id: uid(), name: "Nubank", limit: 2000, invoice: 850.3, due: "10" },
];
const seedDebts = [
  { id: uid(), creditor: "Cartão XPTO (atraso)", original: 1200, current: 1450, installments: 1, installmentValue: 1450, due: "2026-09-15", status: "Negativado SPC/Serasa", priority: "Alta" },
];

// ---------------------------------------------------------------
// small building blocks
// ---------------------------------------------------------------
function Field({ label, children }) {
  return (
    <label className="flex flex-col gap-1 text-sm">
      <span style={{ color: TEXT_DIM }} className="text-xs uppercase tracking-wide">{label}</span>
      {children}
    </label>
  );
}

const inputStyle = {
  background: PAPER,
  border: `1px solid ${LINE}`,
  color: TEXT,
};

function TabButton({ active, onClick, icon: Icon, children }) {
  return (
    <button
      onClick={onClick}
      className="flex items-center gap-2 px-3 py-2 rounded-lg text-sm font-semibold transition-colors"
      style={active ? { background: INK, color: PAPER } : { background: "transparent", color: TEXT_DIM }}
    >
      <Icon size={16} />
      <span className="hidden sm:inline">{children}</span>
    </button>
  );
}

// ---------------------------------------------------------------
// Gauge (signature element): thermometer for saldo do mês
// ---------------------------------------------------------------
function SaldoGauge({ income, spent }) {
  const pct = income > 0 ? Math.min(spent / income, 1.4) : 0;
  const over = spent > income && income > 0;
  const fillPct = Math.min(pct, 1) * 100;
  const barColor = over ? ALERT : pct > 0.85 ? GOLD : OK;
  return (
    <div className="w-full">
      <div className="flex items-baseline justify-between mb-2">
        <span className="text-xs uppercase tracking-wide" style={{ color: TEXT_DIM }}>
          Quanto da renda já foi gasto
        </span>
        <span className="text-sm font-bold" style={{ ...mono, color: barColor }}>
          {income > 0 ? `${Math.round(pct * 100)}%` : "—"}
        </span>
      </div>
      <div className="relative h-4 rounded-full overflow-hidden" style={{ background: PAPER_DIM, border: `1px solid ${LINE}` }}>
        <div
          className="h-full rounded-full transition-all"
          style={{ width: `${fillPct}%`, background: barColor }}
        />
        {income > 0 && (
          <div className="absolute top-0 bottom-0" style={{ left: "71.4%", width: 1, background: TEXT_DIM, opacity: 0.4 }} />
        )}
      </div>
      {over && (
        <div className="flex items-center gap-1.5 mt-2 text-xs font-semibold" style={{ color: ALERT }}>
          <AlertTriangle size={13} /> Passou da renda em {brl(spent - income)}
        </div>
      )}
    </div>
  );
}

// ---------------------------------------------------------------
// App
// ---------------------------------------------------------------
export default function App() {
  const [tab, setTab] = useState("visao");
  const [refMonth, setRefMonth] = useState("2026-08");
  const [income, setIncome] = useState(4200);
  const [transactions, setTransactions] = useState(seedTransactions);
  const [cards, setCards] = useState(seedCards);
  const [debts, setDebts] = useState(seedDebts);

  const monthTx = useMemo(
    () => transactions.filter((t) => t.date.startsWith(refMonth)),
    [transactions, refMonth]
  );
  const totalSpent = useMemo(() => monthTx.reduce((s, t) => s + Number(t.value || 0), 0), [monthTx]);
  const saldo = income - totalSpent;
  const totalDebts = useMemo(() => debts.reduce((s, d) => s + Number(d.current || 0), 0), [debts]);
  const totalInvoices = useMemo(() => cards.reduce((s, c) => s + Number(c.invoice || 0), 0), [cards]);
  const negativado = debts.some((d) => d.status === "Negativado SPC/Serasa");

  const byCategory = useMemo(() => {
    const map = {};
    monthTx.forEach((t) => { map[t.category] = (map[t.category] || 0) + Number(t.value || 0); });
    return Object.entries(map)
      .map(([name, value]) => ({ name, value }))
      .sort((a, b) => b.value - a.value);
  }, [monthTx]);

  const last6 = useMemo(() => {
    const months = [];
    let m = refMonth;
    for (let i = 0; i < 6; i++) { months.unshift(m); m = shiftMonth(m, -1); }
    return months.map((ym) => ({
      mes: monthLabel(ym).split(" de ")[0].slice(0, 3),
      gasto: transactions.filter((t) => t.date.startsWith(ym)).reduce((s, t) => s + Number(t.value || 0), 0),
    }));
  }, [transactions, refMonth]);

  return (
    <div className="w-full min-h-screen" style={{ background: PAPER, color: TEXT }}>
      <div className="max-w-4xl mx-auto px-4 py-6">
        {/* Header */}
        <div className="flex items-center justify-between mb-1">
          <div>
            <h1 className="text-2xl sm:text-3xl font-bold" style={serif}>Painel Financeiro</h1>
            <p className="text-xs" style={{ color: TEXT_DIM }}>Controle da família, mês a mês</p>
          </div>
          <div className="flex items-center gap-1 rounded-lg px-1 py-1" style={{ background: PAPER_DIM, border: `1px solid ${LINE}` }}>
            <button onClick={() => setRefMonth(shiftMonth(refMonth, -1))} className="p-1.5 rounded-md hover:opacity-70">
              <ChevronLeft size={16} />
            </button>
            <span className="text-sm font-semibold px-1 min-w-[110px] text-center" style={serif}>{monthLabel(refMonth)}</span>
            <button onClick={() => setRefMonth(shiftMonth(refMonth, 1))} className="p-1.5 rounded-md hover:opacity-70">
              <ChevronRight size={16} />
            </button>
          </div>
        </div>

        {negativado && (
          <div className="flex items-center gap-2 mt-4 px-3 py-2 rounded-lg text-sm font-semibold" style={{ background: ALERT_BG, color: ALERT }}>
            <ShieldAlert size={16} /> Tem dívida negativada no SPC/Serasa — veja a aba Dívidas.
          </div>
        )}

        {/* Tabs */}
        <div className="flex gap-1 mt-5 mb-5 p-1 rounded-xl" style={{ background: PAPER_DIM, border: `1px solid ${LINE}`, width: "fit-content" }}>
          <TabButton active={tab === "visao"} onClick={() => setTab("visao")} icon={LayoutGrid}>Visão geral</TabButton>
          <TabButton active={tab === "lanc"} onClick={() => setTab("lanc")} icon={Receipt}>Lançamentos</TabButton>
          <TabButton active={tab === "cartoes"} onClick={() => setTab("cartoes")} icon={CreditCard}>Cartões</TabButton>
          <TabButton active={tab === "dividas"} onClick={() => setTab("dividas")} icon={Landmark}>Dívidas</TabButton>
        </div>

        {tab === "visao" && (
          <VisaoGeral
            income={income} setIncome={setIncome}
            totalSpent={totalSpent} saldo={saldo}
            totalDebts={totalDebts} totalInvoices={totalInvoices}
            byCategory={byCategory} last6={last6}
          />
        )}
        {tab === "lanc" && (
          <Lancamentos transactions={monthTx} setTransactions={setTransactions} allTransactions={transactions} refMonth={refMonth} />
        )}
        {tab === "cartoes" && <Cartoes cards={cards} setCards={setCards} />}
        {tab === "dividas" && <Dividas debts={debts} setDebts={setDebts} />}
      </div>
    </div>
  );
}

// ---------------------------------------------------------------
// Visão Geral
// ---------------------------------------------------------------
function StatCard({ label, value, tone, icon: Icon }) {
  const bg = tone === "ok" ? OK_BG : tone === "alert" ? ALERT_BG : tone === "gold" ? GOLD_BG : PAPER_DIM;
  const fg = tone === "ok" ? OK : tone === "alert" ? ALERT : tone === "gold" ? GOLD : TEXT;
  return (
    <div className="rounded-xl p-4 flex flex-col gap-2" style={{ background: bg, border: `1px solid ${LINE}` }}>
      <div className="flex items-center justify-between">
        <span className="text-xs uppercase tracking-wide" style={{ color: fg, opacity: 0.85 }}>{label}</span>
        <Icon size={16} color={fg} />
      </div>
      <span className="text-xl font-bold" style={{ ...mono, color: fg }}>{brl(value)}</span>
    </div>
  );
}

function VisaoGeral({ income, setIncome, totalSpent, saldo, totalDebts, totalInvoices, byCategory, last6 }) {
  return (
    <div className="flex flex-col gap-5">
      <div className="rounded-xl p-5" style={{ background: INK, color: PAPER }}>
        <div className="flex flex-col sm:flex-row sm:items-center gap-4 justify-between">
          <div className="flex-1">
            <Field label="Renda total do mês">
              <input
                type="number"
                value={income}
                onChange={(e) => setIncome(Number(e.target.value))}
                className="w-full sm:w-48 px-2 py-1.5 rounded-md text-sm font-semibold"
                style={{ ...mono, background: "#0F241F", border: "1px solid #2E4A42", color: PAPER }}
              />
            </Field>
          </div>
          <div className="flex-1 min-w-[220px]">
            <SaldoGauge income={income} spent={totalSpent} />
          </div>
          <div className="text-right">
            <div className="text-xs uppercase tracking-wide" style={{ opacity: 0.7 }}>Saldo do mês</div>
            <div className="text-2xl font-bold flex items-center gap-1 justify-end" style={{ ...mono, color: saldo < 0 ? "#F0A98F" : "#A9D0B4" }}>
              {saldo < 0 ? <TrendingDown size={20} /> : <TrendingUp size={20} />}
              {brl(saldo)}
            </div>
          </div>
        </div>
      </div>

      <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
        <StatCard label="Gastos do mês" value={totalSpent} tone="alert" icon={Receipt} />
        <StatCard label="Renda do mês" value={income} tone="ok" icon={Wallet} />
        <StatCard label="Faturas de cartão" value={totalInvoices} tone="gold" icon={CreditCard} />
        <StatCard label="Total em dívidas" value={totalDebts} tone="alert" icon={Landmark} />
      </div>

      <div className="grid sm:grid-cols-2 gap-4">
        <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
          <h3 className="text-sm font-bold mb-3" style={serif}>Gastos por categoria</h3>
          {byCategory.length === 0 ? (
            <p className="text-sm" style={{ color: TEXT_DIM }}>Nenhum lançamento neste mês ainda.</p>
          ) : (
            <div className="flex items-center gap-4">
              <div style={{ width: 140, height: 140 }}>
                <ResponsiveContainer width="100%" height="100%">
                  <PieChart>
                    <Pie data={byCategory} dataKey="value" nameKey="name" innerRadius={35} outerRadius={65} paddingAngle={1}>
                      {byCategory.map((_, i) => <Cell key={i} fill={CAT_COLORS[i % CAT_COLORS.length]} />)}
                    </Pie>
                    <Tooltip formatter={(v) => brl(v)} />
                  </PieChart>
                </ResponsiveContainer>
              </div>
              <div className="flex-1 flex flex-col gap-1.5 max-h-[140px] overflow-y-auto pr-1">
                {byCategory.map((c, i) => (
                  <div key={c.name} className="flex items-center justify-between text-xs">
                    <span className="flex items-center gap-1.5 truncate">
                      <span className="w-2 h-2 rounded-full shrink-0" style={{ background: CAT_COLORS[i % CAT_COLORS.length] }} />
                      {c.name}
                    </span>
                    <span style={mono}>{brl(c.value)}</span>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>

        <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
          <h3 className="text-sm font-bold mb-3" style={serif}>Últimos 6 meses</h3>
          <div style={{ width: "100%", height: 160 }}>
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={last6}>
                <CartesianGrid strokeDasharray="3 3" stroke={LINE} vertical={false} />
                <XAxis dataKey="mes" tick={{ fontSize: 11, fill: TEXT_DIM }} axisLine={{ stroke: LINE }} tickLine={false} />
                <YAxis tick={{ fontSize: 10, fill: TEXT_DIM }} axisLine={false} tickLine={false} width={40} />
                <Tooltip formatter={(v) => brl(v)} />
                <Bar dataKey="gasto" fill={INK} radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>
    </div>
  );
}

// ---------------------------------------------------------------
// Lançamentos
// ---------------------------------------------------------------
function Lancamentos({ transactions, setTransactions, allTransactions, refMonth }) {
  const [form, setForm] = useState({
    date: `${refMonth}-01`, desc: "", category: CATEGORIES[0], payment: PAYMENTS[0], type: TYPES[1], value: "",
  });

  const add = () => {
    if (!form.desc || !form.value) return;
    setTransactions([...allTransactions, { id: uid(), ...form, value: Number(form.value), paid: false }]);
    setForm({ ...form, desc: "", value: "" });
  };
  const remove = (id) => setTransactions(allTransactions.filter((t) => t.id !== id));
  const togglePaid = (id) => setTransactions(allTransactions.map((t) => t.id === id ? { ...t, paid: !t.paid } : t));

  return (
    <div className="flex flex-col gap-4">
      <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <h3 className="text-sm font-bold mb-3" style={serif}>Novo lançamento</h3>
        <div className="grid grid-cols-2 sm:grid-cols-6 gap-2">
          <Field label="Data">
            <input type="date" value={form.date} onChange={(e) => setForm({ ...form, date: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Descrição">
            <input type="text" value={form.desc} placeholder="Ex: mercado" onChange={(e) => setForm({ ...form, desc: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Categoria">
            <select value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle}>
              {CATEGORIES.map((c) => <option key={c}>{c}</option>)}
            </select>
          </Field>
          <Field label="Pagamento">
            <select value={form.payment} onChange={(e) => setForm({ ...form, payment: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle}>
              {PAYMENTS.map((c) => <option key={c}>{c}</option>)}
            </select>
          </Field>
          <Field label="Tipo">
            <select value={form.type} onChange={(e) => setForm({ ...form, type: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle}>
              {TYPES.map((c) => <option key={c}>{c}</option>)}
            </select>
          </Field>
          <Field label="Valor">
            <div className="flex gap-1">
              <input type="number" value={form.value} placeholder="0,00" onChange={(e) => setForm({ ...form, value: e.target.value })}
                className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
              <button onClick={add} className="px-2 rounded-md shrink-0" style={{ background: INK, color: PAPER }}>
                <Plus size={16} />
              </button>
            </div>
          </Field>
        </div>
      </div>

      <div className="rounded-xl overflow-hidden" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <div className="grid grid-cols-[auto,1fr,auto,auto,auto] sm:grid-cols-[90px,1fr,140px,110px,auto,auto] gap-2 px-4 py-2 text-xs uppercase tracking-wide font-semibold"
          style={{ color: TEXT_DIM, borderBottom: `1px solid ${LINE}` }}>
          <span>Data</span><span>Descrição</span><span className="hidden sm:block">Categoria</span><span className="hidden sm:block text-right">Valor</span><span>Pago</span><span></span>
        </div>
        {transactions.length === 0 && (
          <p className="text-sm text-center py-8" style={{ color: TEXT_DIM }}>Nenhum lançamento neste mês.</p>
        )}
        {[...transactions].sort((a, b) => b.date.localeCompare(a.date)).map((t) => (
          <div key={t.id} className="grid grid-cols-[auto,1fr,auto,auto,auto] sm:grid-cols-[90px,1fr,140px,110px,auto,auto] gap-2 px-4 py-2.5 items-center text-sm"
            style={{ borderBottom: `1px solid ${LINE}` }}>
            <span style={{ ...mono, color: TEXT_DIM }} className="text-xs">{t.date.slice(8, 10)}/{t.date.slice(5, 7)}</span>
            <span className="truncate">{t.desc}<span className="sm:hidden block text-xs" style={{ color: TEXT_DIM }}>{t.category}</span></span>
            <span className="hidden sm:block text-xs" style={{ color: TEXT_DIM }}>{t.category}</span>
            <span className="hidden sm:block text-right font-semibold" style={mono}>{brl(t.value)}</span>
            <button onClick={() => togglePaid(t.id)} className="w-5 h-5 rounded-full flex items-center justify-center"
              style={{ background: t.paid ? OK_BG : PAPER_DIM, border: `1px solid ${t.paid ? OK : LINE}` }}>
              {t.paid && <div className="w-2.5 h-2.5 rounded-full" style={{ background: OK }} />}
            </button>
            <button onClick={() => remove(t.id)} className="p-1 rounded-md hover:opacity-60" style={{ color: ALERT }}>
              <Trash2 size={14} />
            </button>
          </div>
        ))}
      </div>
    </div>
  );
}

// ---------------------------------------------------------------
// Cartões
// ---------------------------------------------------------------
function Cartoes({ cards, setCards }) {
  const [form, setForm] = useState({ name: "", limit: "", invoice: "", due: "" });
  const add = () => {
    if (!form.name) return;
    setCards([...cards, { id: uid(), ...form, limit: Number(form.limit) || 0, invoice: Number(form.invoice) || 0 }]);
    setForm({ name: "", limit: "", invoice: "", due: "" });
  };
  const remove = (id) => setCards(cards.filter((c) => c.id !== id));

  return (
    <div className="flex flex-col gap-4">
      <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <h3 className="text-sm font-bold mb-3" style={serif}>Novo cartão</h3>
        <div className="grid grid-cols-2 sm:grid-cols-5 gap-2">
          <Field label="Cartão">
            <input value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} placeholder="Ex: Nubank"
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Limite">
            <input type="number" value={form.limit} onChange={(e) => setForm({ ...form, limit: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Fatura atual">
            <input type="number" value={form.invoice} onChange={(e) => setForm({ ...form, invoice: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Vencimento (dia)">
            <input value={form.due} onChange={(e) => setForm({ ...form, due: e.target.value })} placeholder="Ex: 10"
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <div className="flex items-end">
            <button onClick={add} className="w-full px-3 py-1.5 rounded-md text-sm font-semibold flex items-center justify-center gap-1" style={{ background: INK, color: PAPER }}>
              <Plus size={14} /> Adicionar
            </button>
          </div>
        </div>
      </div>

      <div className="grid sm:grid-cols-2 gap-3">
        {cards.map((c) => {
          const pct = c.limit > 0 ? Math.min((c.invoice / c.limit) * 100, 100) : 0;
          const tone = pct > 80 ? ALERT : pct > 50 ? GOLD : OK;
          return (
            <div key={c.id} className="rounded-xl p-4 relative" style={{ background: "white", border: `1px solid ${LINE}` }}>
              <button onClick={() => remove(c.id)} className="absolute top-3 right-3 p-1 rounded-md hover:opacity-60" style={{ color: TEXT_DIM }}>
                <X size={14} />
              </button>
              <div className="flex items-center gap-2 mb-1">
                <CreditCard size={16} style={{ color: GOLD }} />
                <span className="font-bold" style={serif}>{c.name}</span>
              </div>
              <div className="text-lg font-bold" style={{ ...mono, color: tone }}>{brl(c.invoice)}</div>
              <div className="text-xs mb-2" style={{ color: TEXT_DIM }}>de {brl(c.limit)} de limite · vence dia {c.due || "—"}</div>
              <div className="h-2 rounded-full overflow-hidden" style={{ background: PAPER_DIM }}>
                <div className="h-full rounded-full" style={{ width: `${pct}%`, background: tone }} />
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}

// ---------------------------------------------------------------
// Dívidas
// ---------------------------------------------------------------
function Dividas({ debts, setDebts }) {
  const [form, setForm] = useState({
    creditor: "", original: "", current: "", installments: "", installmentValue: "", due: "", status: DEBT_STATUS[0], priority: PRIORITY[1],
  });
  const add = () => {
    if (!form.creditor) return;
    setDebts([...debts, {
      id: uid(), ...form,
      original: Number(form.original) || 0, current: Number(form.current) || 0,
      installments: Number(form.installments) || 0, installmentValue: Number(form.installmentValue) || 0,
    }]);
    setForm({ creditor: "", original: "", current: "", installments: "", installmentValue: "", due: "", status: DEBT_STATUS[0], priority: PRIORITY[1] });
  };
  const remove = (id) => setDebts(debts.filter((d) => d.id !== id));

  const sorted = [...debts].sort((a, b) => {
    const order = { Alta: 0, Média: 1, Baixa: 2 };
    return order[a.priority] - order[b.priority];
  });
  const total = debts.reduce((s, d) => s + d.current, 0);

  return (
    <div className="flex flex-col gap-4">
      <div className="rounded-xl p-4" style={{ background: "white", border: `1px solid ${LINE}` }}>
        <h3 className="text-sm font-bold mb-3" style={serif}>Nova dívida</h3>
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-2 mb-2">
          <Field label="Credor">
            <input value={form.creditor} onChange={(e) => setForm({ ...form, creditor: e.target.value })} placeholder="Ex: Cartão XPTO"
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Valor original">
            <input type="number" value={form.original} onChange={(e) => setForm({ ...form, original: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Valor atual em aberto">
            <input type="number" value={form.current} onChange={(e) => setForm({ ...form, current: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
          <Field label="Vencimento">
            <input type="date" value={form.due} onChange={(e) => setForm({ ...form, due: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle} />
          </Field>
        </div>
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
          <Field label="Status">
            <select value={form.status} onChange={(e) => setForm({ ...form, status: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle}>
              {DEBT_STATUS.map((s) => <option key={s}>{s}</option>)}
            </select>
          </Field>
          <Field label="Prioridade">
            <select value={form.priority} onChange={(e) => setForm({ ...form, priority: e.target.value })}
              className="px-2 py-1.5 rounded-md text-sm w-full" style={inputStyle}>
              {PRIORITY.map((s) => <option key={s}>{s}</option>)}
            </select>
          </Field>
          <div className="col-span-2 flex items-end">
            <button onClick={add} className="w-full px-3 py-1.5 rounded-md text-sm font-semibold flex items-center justify-center gap-1" style={{ background: INK, color: PAPER }}>
              <Plus size={14} /> Adicionar dívida
            </button>
          </div>
        </div>
      </div>

      <div className="flex items-center justify-between px-1">
        <span className="text-sm font-semibold" style={serif}>Total em aberto</span>
        <span className="text-lg font-bold" style={{ ...mono, color: ALERT }}>{brl(total)}</span>
      </div>

      <div className="flex flex-col gap-2">
        {sorted.map((d) => {
          const isNeg = d.status === "Negativado SPC/Serasa";
          return (
            <div key={d.id} className="rounded-xl p-4 flex items-center gap-3"
              style={{ background: isNeg ? ALERT_BG : "white", border: `1px solid ${isNeg ? ALERT : LINE}` }}>
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-2">
                  <span className="font-bold truncate" style={serif}>{d.creditor}</span>
                  <span className="text-[10px] px-1.5 py-0.5 rounded-full font-semibold shrink-0"
                    style={{ background: d.priority === "Alta" ? ALERT : d.priority === "Média" ? GOLD_BG : PAPER_DIM, color: d.priority === "Alta" ? "white" : d.priority === "Média" ? GOLD : TEXT_DIM }}>
                    {d.priority}
                  </span>
                </div>
                <div className="text-xs mt-0.5" style={{ color: isNeg ? ALERT : TEXT_DIM }}>
                  {isNeg && <ShieldAlert size={11} className="inline mr-1 -mt-0.5" />}
                  {d.status} {d.due && `· vence ${d.due.slice(8, 10)}/${d.due.slice(5, 7)}`}
                </div>
              </div>
              <div className="text-right shrink-0">
                <div className="font-bold" style={{ ...mono, color: isNeg ? ALERT : TEXT }}>{brl(d.current)}</div>
                {d.original > 0 && <div className="text-[11px]" style={{ ...mono, color: TEXT_DIM }}>orig. {brl(d.original)}</div>}
              </div>
              <button onClick={() => remove(d.id)} className="p-1 rounded-md hover:opacity-60 shrink-0" style={{ color: TEXT_DIM }}>
                <Trash2 size={14} />
              </button>
            </div>
          );
        })}
        {sorted.length === 0 && <p className="text-sm text-center py-6" style={{ color: TEXT_DIM }}>Nenhuma dívida cadastrada.</p>}
      </div>
    </div>
  );
}
