require 'rails_helper'

RSpec.describe Accounts::BalancePresenter do
  let(:account) { create(:account, bill_reserve_target_in_cents: 5000) }
  let(:goal) do
    create(:goal, user_ids: account.user_ids, creator: account.users.first)
  end
  let(:goal2) do
    create(:goal, user_ids: account.user_ids, creator: account.users.first)
  end
  let(:subject) { described_class.new(account: account) }

  before do
    allow(account).to receive(:available_balance).and_return 100_000
    allow(account).to receive(:current_balance).and_return 120_000
    source = create(:system_account_admin)
    goal.goal_ledger_items.create!(
      credit_amount_in_cents: 50_000,
      ending_balance_in_cents: 50_000,
      source: source
    )
    goal2.goal_ledger_items.create!(
      credit_amount_in_cents: 35_000,
      ending_balance_in_cents: 35_000,
      source: source
    )
    allow(account).to receive(:goals).and_return(
      Goal.where(id: [goal.id, goal2.id])
    )
  end

  describe '#present' do
    it 'returns the expected response' do
      expect(subject.present).to eq OpenStruct.new(
           id: account.id,
           total_current_balance: 120_000,
           total_balance: 100_000,
           savings_balance: 85_000,
           checking_balance: 15_000,
           available_checking_balance: 10_000,
           bill_reserve_target_balance: 5000,
           bill_reserve_balance: 5000,
           last_updated_at: nil
         )
    end
  end

  describe '#balance' do
    it 'returns the available_balance for the account' do
      expect(subject.balance).to eq 100_000
    end
  end

  describe '#savings_balance' do
    it 'returns the sum of the goal balances' do
      expect(subject.savings_balance).to eq 85_000
    end
  end

  describe '#checking_balance' do
    it 'returns the difference between the available balance and the savings balance' do
      expect(subject.checking_balance).to eq 15_000
    end
  end

  describe '#bill_reserve_balance' do
    it 'returns 0 if the account doesnt have a target' do
      account.update(bill_reserve_target_in_cents: 0)
      expect(subject.bill_reserve_balance).to eq 0
    end

    it 'returns 0 if the checking balance is 0' do
      expect(subject).to receive(:checking_balance).at_least(1)
        .times.and_return 0
      expect(subject.bill_reserve_balance).to eq 0
    end

    it 'returns 0 if the checking balance is in overdraft' do
      expect(subject).to receive(:checking_balance).at_least(1)
        .times.and_return -100
      expect(subject.bill_reserve_balance).to eq 0
    end

    it 'returns the max target amount if the checking balance is greater than the target' do
      expect(subject.bill_reserve_balance).to eq 5000
    end

    it 'returns the max target amount if the checking balance is equal to the target' do
      expect(subject).to receive(:checking_balance).at_least(1)
        .times.and_return account.bill_reserve_target_in_cents
      expect(subject.bill_reserve_balance).to eq account
           .bill_reserve_target_in_cents
    end

    it 'returns the partial amount of the target of the bill reserve if the checking is less than' do
      amt = (account.bill_reserve_target_in_cents - 100)
      expect(subject).to receive(:checking_balance).at_least(1)
        .times.and_return amt
      expect(subject.bill_reserve_balance).to eq amt
    end
  end

  describe '#bill_reserve_target_balance' do
    it 'returns the accounts bill reserve target' do
      expect(subject.bill_reserve_target_balance).to eq account
           .bill_reserve_target_in_cents
    end
  end
end
