import type { DebtInteraction, Person } from '../types';

export type PersonBalance = {
  person: Person;
  balance: number;
};

export type PeopleSummary = {
  totalReceivable: number;
  totalPayable: number;
  netPosition: number;
  potentialSettlement: number;
};

export const calculateInteractionBalance = (
  interactions: DebtInteraction[],
): number => {
  const balanceInCents = interactions.reduce((balance, interaction) => {
    const amountInCents = Math.round(interaction.amount * 100);
    switch (interaction.type) {
      case 'owed_to_me':
        return balance + amountInCents;

      case 'payment_received':
        return balance - amountInCents;

      case 'i_owe':
        return balance - amountInCents;

      case 'payment_sent':
        return balance + amountInCents;

      default:
        return balance;
    }
  }, 0);

  return balanceInCents / 100;
};

export const calculatePersonBalance = (
  personId: string,
  interactions: DebtInteraction[],
): number => {
  const personInteractions = interactions.filter(
    (interaction) => interaction.personId === personId,
  );

  return calculateInteractionBalance(personInteractions);
};

export const calculatePeopleBalances = (
  people: Person[],
  interactions: DebtInteraction[],
): PersonBalance[] => {
  return people.map((person) => ({
    person,
    balance: calculatePersonBalance(person.id, interactions),
  }));
};

export const calculatePeopleSummary = (
  balances: PersonBalance[],
): PeopleSummary => {
  const totalReceivable = balances
    .filter(({ balance }) => balance > 0)
    .reduce((total, { balance }) => total + balance, 0);

  const totalPayable = balances
    .filter(({ balance }) => balance < 0)
    .reduce((total, { balance }) => total + Math.abs(balance), 0);

  return {
    totalReceivable,
    totalPayable,
    netPosition: totalReceivable - totalPayable,
    potentialSettlement: Math.min(totalReceivable, totalPayable),
  };
};

export const getBalanceLabel = (balance: number): string => {
  if (balance > 0) {
    return 'Owes you';
  }

  if (balance < 0) {
    return 'You owe';
  }

  return 'Settled';
};

export const getBalanceAmount = (balance: number): number => {
  return Math.abs(balance);
};
