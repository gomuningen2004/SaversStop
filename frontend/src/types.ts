/*
 * Account Types
 */

export type AccountClassification = 'asset' | 'liability';

export type AccountType = {
  id: string;
  name: string;
  classification: AccountClassification;
  active: boolean;
};

export type AccountTypesResponse = {
  accountTypes: AccountType[];
};

/*
 * Accounts
 */

export type Account = {
  id: string;
  name: string;
  accountTypeId: string;
  currentBalance: number;
  active: boolean;
};

export type AccountsResponse = {
  accounts: Account[];
};

/*
 * Categories
 */

export type Category = {
  id: string;
  name: string;
  active: boolean;
};

export type CategoriesResponse = {
  categories: Category[];
};

/*
 * Transfers
 */

export type Transfer = {
  id: string;
  transferDate: string;
};

export type TransfersResponse = {
  transfers: Transfer[];
};

/*
 * Transactions
 */

export type Transaction = {
  id: string;
  transactionDate: string;
  createdAt?: string;

  /*
   * Normal transactions can have a reason.
   * Self-transfers do not need one.
   */
  reason?: string | null;

  /*
   * References a category.
   */
  categoryId: string;

  /*
   * References an account.
   */
  accountId: string;

  amount: number;

  type: 'sent' | 'received';

  /*
   * Present only for self-transfer transactions.
   * Normal transactions have null/undefined.
   */
  transferId?: string | null;
};

export type TransactionsResponse = {
  transactions: Transaction[];
};

export type RecurrenceUnit = 'day' | 'week' | 'month' | 'year';

export type RecurringTransactionSchedule = {
  id: string;
  reason: string;
  type: 'sent' | 'received';
  categoryId: string | null;
  accountId: string;
  amount: number;
  nextDueDate: string;
  intervalCount: number;
  intervalUnit: RecurrenceUnit;
};

export type RecurringTransactionForm = {
  reason: string;
  type: 'sent' | 'received';
  categoryId: string;
  accountId: string;
  amount: string;
  nextDueDate: string;
  intervalCount: string;
  intervalUnit: RecurrenceUnit;
};

export type RecordTransactionForm = {
  transactionDate: string;
  amount: string;
};

/*
 * Goals
 */

export type Goal = {
  id: string;
  name: string;

  accountId: string;
  accountName: string | null;

  targetAmount: number;
  savedAmount: number;
  monthlyContribution: number;
  targetDate: string;
  status: 'active' | 'completed';
};

export type GoalsResponse = {
  goals: Goal[];
};

/*
 * People
 */

export type Person = {
  id: string;
  name: string;
  active: boolean;
  createdAt: string;
};

export type PeopleResponse = {
  people: Person[];
};

/*
 * Debt Interactions
 */

export type DebtInteraction = {
  id: string;
  personId: string;
  interactionDate: string;
  createdAt?: string;
  updatedAt?: string;
  amount: number;
  type: 'owed_to_me' | 'payment_received' | 'i_owe' | 'payment_sent';
  reason: string;
};

export type DebtInteractionsResponse = {
  interactions: DebtInteraction[];
};

/*
 * Budgets
 */

export type Budget = {
  id: string;
  month: string;
  categoryId: string;
  amount: number;
};

export type BudgetsResponse = {
  budgets: Budget[];
};
