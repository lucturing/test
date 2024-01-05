require 'rails_helper'

RSpec.describe Accounts::BalancePresenter do
  let_it_be(:account) { create(:account, bill_reserve_window_days: 14) }
  let_it_be(:user) { account.users.first }
  let_it_be(:counterparty) { create :counterparty, :ach, creator: user }
  let_it_be(:goal) do
    create(
      :goal,
      account: account,
      user_ids: account.user_ids,
      creator: account.users.first
    )
  end
  let_it_be(:goal2) do
    create(
      :goal,
      account: account,
      user_ids: account.user_ids,
      creator: account.users.first
    )
  end
  let_it_be(:bill) do
    create(
      :bill,
      :autopay,
      :skip_payment_creation,
      creator: account.users.first,
      day_one: 1.day.from_now.day,
      from: account,
      account: account,
      reserve_mode: 'smart'
    )
  end
  let_it_be(:manual_bill) do
    create(
      :bill,
      :autopay,
      :skip_payment_creation,
      day_one: 1.days.from_now.day,
      creator: account.users.first,
      from: counterparty,
      account: account,
      reserve_mode: 'manual'
    )
  end
  let_it_be(:bill_reserve) do
    manual_bill.bill_reserve.tap do |br|
      create(
        :ledger_item,
        credit_amount_in_cents: 20_00,
        ending_balance_in_cents: 20_00,
        subaccount: br,
        source: create(:tran)
      )
    end
  end
  let_it_be(:upcoming_bp) do
    create(
      :bill_payment,
      account: account,
      amount_in_cents: 234,
      due_date: 1.week.from_now,
      bill: bill
    )
  end
  let_it_be(:upcoming_manual_bp) do
    create(
      :bill_payment,
      account: account,
      amount_in_cents: 766,
      due_date: 1.week.from_now,
      bill: manual_bill
    )
  end
  let_it_be(:paid_in_range_bp) do
    create(
      :bill_payment,
      :paid,
      account: account,
      amount_in_cents: 234,
      due_date: 1.week.ago,
      bill: bill,
      transaction_appeared_at: 3.days.ago
    )
  end

  let_it_be(:out_of_range_unpaid_bp) do
    create(
      :bill_payment,
      account: account,
      amount_in_cents: 10_000,
      due_date: 2.months.ago,
      bill: bill
    )
  end

  let(:subject) { described_class.new(account: account) }

  before do
    allow(account).to receive(:available_balance).and_return 1000_00
    allow(account).to receive(:current_balance).and_return 1200_00
    goal.ledger_items.create!(
      credit_amount_in_cents: 50_000,
      ending_balance_in_cents: 50_000,
      source: create(:tran, account: goal.account)
    )
    goal2.ledger_items.create!(
      credit_amount_in_cents: 35_000,
      ending_balance_in_cents: 35_000,
      source: create(:tran, account: goal.account)
    )
    allow(account).to receive(:goals).and_return(
      Goal.where(id: [goal.id, goal2.id])
    )
  end

  let(:upcoming_bill_amt) do
    [upcoming_bp, upcoming_manual_bp].sum(&:amount_in_cents)
  end

  describe '#present' do
    it 'returns the expected response' do
      expect(subject.present).to eq OpenStruct.new(
           id: account.id,
           total_current_balance: 1200_00,
           total_balance: 1000_00,
           savings_balance: 850_00,
           checking_balance: 130_00,
           available_checking_balance: 127_66,
           smart_reserve_balance: upcoming_bp.amount_in_cents,
           smart_reserve_target: upcoming_bp.amount_in_cents,
           manual_reserve_balance: bill_reserve.balance_in_cents,
           manual_reserve_target: upcoming_manual_bp.amount_in_cents,
           bill_reserve_target_balance: upcoming_bill_amt,
           bill_reserve_balance:
             upcoming_bp.amount_in_cents + bill_reserve.balance_in_cents,
           bill_reserve_underfunded: false,
           last_updated_at: nil
         )
    end
  end

  describe '#balance' do
    it 'returns the available_balance for the account' do
      expect(subject.balance).to eq 1000_00
    end
  end

  describe '#savings_balance' do
    it 'returns the sum of the goal balances' do
      expect(subject.savings_balance).to eq 850_00
    end
  end

  describe '#checking_balance' do
    it 'returns the difference between the available balance and the subaccount balances' do
      expect(subject.checking_balance).to eq 150_00 -
           bill_reserve.balance_in_cents
    end
  end

  describe '#smart_reserve_balance' do
    it 'returns 0 if the checking balance is 0' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return 0
      expect(subject.smart_reserve_balance).to eq 0
    end

    it 'returns 0 if the checking balance is in overdraft' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return -1_00
      expect(subject.smart_reserve_balance).to eq 0
    end
  end

  describe '#bill_reserve_balance' do
    context 'if the account doesnt have any bill targets or bill reserves' do
      before do
        Bill.destroy_all
        BillPayment.destroy_all
        BillReserve.destroy_all
      end

      it 'returns 0' do
        expect(subject.bill_reserve_balance).to eq 0
      end
    end

    context 'if the account doesnt have any bill targets, only bill reserves' do
      before { BillPayment.destroy_all }

      it 'returns the amount in bill reserves' do
        expect(subject.bill_reserve_balance).to eq 20_00
      end
    end

    it 'returns flex reserve balance if the checking balance is 0' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return 0
      expect(subject.bill_reserve_balance).to eq bill_reserve.balance_in_cents
    end

    it 'returns flex reserve balance if the checking balance is in overdraft' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return -1_00
      expect(subject.bill_reserve_balance).to eq bill_reserve.balance_in_cents
    end

    it 'returns the max target amount if the checking balance is greater than the target' do
      expect(subject.bill_reserve_balance).to eq upcoming_bp.amount_in_cents +
           bill_reserve.balance_in_cents
    end

    it 'returns the max target amount if the checking balance is equal to the target' do
      allow_any_instance_of(Bills::ReserveTargets).to receive(
        :smart_reserve_target
      ).and_return 500_00
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return 500_00
      expect(subject.bill_reserve_balance).to eq 500_00 +
           bill_reserve.balance_in_cents
    end

    it 'returns the partial amount of the target of the bill reserve if the checking is less than' do
      expect(subject).to receive(:checking_balance)
        .at_least(1)
        .times.and_return 1_00
      expect(subject.bill_reserve_target_balance).to eq upcoming_bill_amt
      expect(subject.bill_reserve_balance).to eq 1_00 +
           bill_reserve.balance_in_cents
    end
  end

  describe '#bill_reserve_target_balance' do
    it 'returns the sum of bill payments in the due date range' do
      expect(subject.bill_reserve_target_balance).to eq upcoming_bill_amt
    end
  end
end
