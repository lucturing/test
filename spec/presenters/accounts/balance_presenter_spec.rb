require 'rails_helper'

RSpec.describe Accounts::BalancePresenter do
  let(:account) { create(:account) }
  let(:goal) do
    create(
      :goal,
      account: account,
      user_ids: account.user_ids,
      creator: account.users.first
    )
  end
  let(:goal2) do
    create(
      :goal,
      account: account,
      user_ids: account.user_ids,
      creator: account.users.first
    )
  end
  let!(:upcoming_bp) do
    create(
      :bill_payment,
      creator: account.users.first,
      account: account,
      from: account,
      amount_in_cents: 234,
      due_date: 1.week.from_now,
      bill_id: 1,
      bill_counterparty:
        create(
          :bill_counterparty,
          creator: account.users.first,
          account: account
        )
    )
  end
  let!(:paid_in_range_bp) do
    create(
      :bill_payment,
      creator: account.users.first,
      account: account,
      from: account,
      amount_in_cents: 234,
      due_date: 1.week.ago,
      bill_id: 1,
      bill_counterparty: upcoming_bp.bill_counterparty,
      transaction_appeared_at: 3.days.ago
    )
  end

  let!(:out_of_range_unpaid_bp) do
    create(
      :bill_payment,
      creator: account.users.first,
      account: account,
      from: account,
      amount_in_cents: 10_000,
      due_date: 1.month.ago - 1.day,
      bill_id: 1,
      bill_counterparty: upcoming_bp.bill_counterparty
    )
  end

  let!(:checkbook_bp) do
    create(
      :bill_payment,
      creator: account.users.first,
      account: account,
      from: account,
      amount_in_cents: 234,
      due_date: 1.day.from_now,
      bill_id: nil,
      bill_counterparty:
        create(
          :bill_counterparty,
          creator: account.users.first,
          account: account
        )
    )
  end

  let(:subject) { described_class.new(account: account) }

  before do
    allow(account).to receive(:available_balance).and_return 100_000
    allow(account).to receive(:current_balance).and_return 120_000
    goal.ledger_items.create!(
      credit_amount_in_cents: 50_000,
      ending_balance_in_cents: 50_000,
      source: Admin.system_account
    )
    goal2.ledger_items.create!(
      credit_amount_in_cents: 35_000,
      ending_balance_in_cents: 35_000,
      source: Admin.system_account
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
           available_checking_balance: 14_766,
           bill_reserve_target_balance: upcoming_bp.amount_in_cents,
           bill_reserve_balance: upcoming_bp.amount_in_cents,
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
    it 'returns 0 if the account doesnt have a bill target' do
      expect(subject).to receive(:bill_reserve_target_balance).and_return 0
      expect(subject.bill_reserve_balance).to eq 0
    end

    it 'returns 0 if the checking balance is 0' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return 0
      expect(subject.bill_reserve_balance).to eq 0
    end

    it 'returns 0 if the checking balance is in overdraft' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return -100
      expect(subject.bill_reserve_balance).to eq 0
    end

    it 'returns the max target amount if the checking balance is greater than the target' do
      expect(subject.bill_reserve_balance).to eq upcoming_bp.amount_in_cents
    end

    it 'returns the max target amount if the checking balance is equal to the target' do
      expect(subject).to receive(:bill_reserve_target_balance)
        .at_least(1)
        .times.and_return 50_000
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return 50_000
      expect(subject.bill_reserve_balance).to eq 50_000
    end

    it 'returns the partial amount of the target of the bill reserve if the checking is less than' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return 100
      expect(subject.bill_reserve_target_balance).to eq 234
      expect(subject.bill_reserve_balance).to eq 100
    end
  end

  describe '#bill_reserve_target_balance' do
    it 'returns the sum of bill payments in the due date range' do
      expect(subject.bill_reserve_target_balance).to eq 234
    end
  end
end
