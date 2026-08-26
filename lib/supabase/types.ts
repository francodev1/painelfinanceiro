export type TransactionType = "Fixo" | "Variável";
export type DebtStatus =
  | "Em dia"
  | "Atrasada"
  | "Negativado SPC/Serasa"
  | "Negociando"
  | "Quitada";
export type DebtPriority = "Alta" | "Média" | "Baixa";
export type MemberRole = "owner" | "member";

type HouseholdRelationship = {
  foreignKeyName: "household_id_fkey";
  columns: ["household_id"];
  isOneToOne: false;
  referencedRelation: "households";
  referencedColumns: ["id"];
};

export interface Database {
  public: {
    Tables: {
      households: {
        Row: {
          id: string;
          name: string;
          created_at: string;
        };
        Insert: {
          id?: string;
          name: string;
          created_at?: string;
        };
        Update: {
          id?: string;
          name?: string;
          created_at?: string;
        };
        Relationships: [];
      };
      household_members: {
        Row: {
          household_id: string;
          user_id: string;
          role: MemberRole;
          created_at: string;
        };
        Insert: {
          household_id: string;
          user_id: string;
          role?: MemberRole;
          created_at?: string;
        };
        Update: {
          household_id?: string;
          user_id?: string;
          role?: MemberRole;
          created_at?: string;
        };
        Relationships: [HouseholdRelationship];
      };
      household_invites: {
        Row: {
          id: string;
          household_id: string;
          email: string;
          invited_by: string | null;
          created_at: string;
        };
        Insert: {
          id?: string;
          household_id: string;
          email: string;
          invited_by?: string | null;
          created_at?: string;
        };
        Update: {
          id?: string;
          household_id?: string;
          email?: string;
          invited_by?: string | null;
          created_at?: string;
        };
        Relationships: [HouseholdRelationship];
      };
      transactions: {
        Row: {
          id: string;
          household_id: string;
          date: string;
          description: string;
          category: string;
          payment_method: string;
          type: TransactionType;
          value: number;
          paid: boolean;
          created_by: string | null;
          created_at: string;
        };
        Insert: {
          id?: string;
          household_id: string;
          date: string;
          description: string;
          category: string;
          payment_method: string;
          type: TransactionType;
          value?: number;
          paid?: boolean;
          created_by?: string | null;
          created_at?: string;
        };
        Update: {
          id?: string;
          household_id?: string;
          date?: string;
          description?: string;
          category?: string;
          payment_method?: string;
          type?: TransactionType;
          value?: number;
          paid?: boolean;
          created_by?: string | null;
          created_at?: string;
        };
        Relationships: [HouseholdRelationship];
      };
      fixed_costs: {
        Row: {
          id: string;
          household_id: string;
          name: string;
          category: string;
          value: number;
          due_day: number;
          active: boolean;
          created_at: string;
        };
        Insert: {
          id?: string;
          household_id: string;
          name: string;
          category: string;
          value?: number;
          due_day: number;
          active?: boolean;
          created_at?: string;
        };
        Update: {
          id?: string;
          household_id?: string;
          name?: string;
          category?: string;
          value?: number;
          due_day?: number;
          active?: boolean;
          created_at?: string;
        };
        Relationships: [HouseholdRelationship];
      };
      cards: {
        Row: {
          id: string;
          household_id: string;
          name: string;
          credit_limit: number;
          invoice: number;
          due_day: number | null;
          created_at: string;
        };
        Insert: {
          id?: string;
          household_id: string;
          name: string;
          credit_limit?: number;
          invoice?: number;
          due_day?: number | null;
          created_at?: string;
        };
        Update: {
          id?: string;
          household_id?: string;
          name?: string;
          credit_limit?: number;
          invoice?: number;
          due_day?: number | null;
          created_at?: string;
        };
        Relationships: [HouseholdRelationship];
      };
      card_invoices: {
        Row: {
          card_id: string;
          household_id: string;
          month: string;
          invoice: number;
        };
        Insert: {
          card_id: string;
          household_id: string;
          month: string;
          invoice?: number;
        };
        Update: {
          card_id?: string;
          household_id?: string;
          month?: string;
          invoice?: number;
        };
        Relationships: [HouseholdRelationship];
      };
      debts: {
        Row: {
          id: string;
          household_id: string;
          creditor: string;
          original_value: number;
          current_value: number;
          installments: number;
          installment_value: number;
          due_date: string | null;
          status: DebtStatus;
          priority: DebtPriority;
          created_at: string;
        };
        Insert: {
          id?: string;
          household_id: string;
          creditor: string;
          original_value?: number;
          current_value?: number;
          installments?: number;
          installment_value?: number;
          due_date?: string | null;
          status?: DebtStatus;
          priority?: DebtPriority;
          created_at?: string;
        };
        Update: {
          id?: string;
          household_id?: string;
          creditor?: string;
          original_value?: number;
          current_value?: number;
          installments?: number;
          installment_value?: number;
          due_date?: string | null;
          status?: DebtStatus;
          priority?: DebtPriority;
          created_at?: string;
        };
        Relationships: [HouseholdRelationship];
      };
      monthly_income: {
        Row: {
          household_id: string;
          month: string;
          income: number;
        };
        Insert: {
          household_id: string;
          month: string;
          income?: number;
        };
        Update: {
          household_id?: string;
          month?: string;
          income?: number;
        };
        Relationships: [HouseholdRelationship];
      };
    };
    Views: Record<string, never>;
    Functions: Record<string, never>;
    Enums: Record<string, never>;
    CompositeTypes: Record<string, never>;
  };
}
