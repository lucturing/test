require 'rails_helper'

RSpec.describe Engagement::BankCalculator, :include_vault_client do
  let_it_be(:bank) { create :bank }
  let_it_be(:account_1) { create :account, bank: bank }
  let_it_be(:account_2) { create :account, bank: bank }
  let_it_be(:account_3) { create :account, bank: bank }
  let_it_be(:account_4) { create :account, bank: bank }
  let_it_be(:user) { account_1.users.first }
  let_it_be(:goal_1) do
    create :goal, account: account_1, balance_in_cents: 30_00
  end
  let_it_be(:bill_1) { create :bill, account: account_1, creator: user }
  let_it_be(:card_1) { create :card, account: account_1 }
  let_it_be(:card_2) { create :card, account: account_2 }
  let_it_be(:card_3) { create :card, account: account_3 }
  let_it_be(:card_4) { create :card, account: account_4 }

  let_it_be(:old_snapshots) do
    [account_1, account_2, account_3, account_4].each do |acc|
      acc.balance_snapshots.create(
        recorded_at: 2.days.ago.beginning_of_day,
        bill_reserve_balance: 3_00
      )
    end
  end

  let_it_be(:newer_snapshots) do
    [account_1, account_2, account_3, account_4].each_with_index do |acc, i|
      bal = i % 2 == 0 ? 0 : 100_00
      acc.balance_snapshots.create(
        recorded_at: 1.day.ago.beginning_of_day,
        bill_reserve_balance: bal
      )
    end
  end

  subject { described_class.new(bank: bank) }

  describe '#avg_goal_balance' do
    it 'returns the average goal balance across all accounts' do
      expect(subject.avg_goal_balance).to eq 750
    end
  end

  describe '#avg_bill_reserve_balance' do
    it 'returns the average of open accounts bill reserve balances' do
      expect(subject.avg_bill_reserve_balance).to eq 50_00
    end
  end

  context 'with card transactions' do
    let_it_be(:old_tx_7mos) do
      create :tran,
             :posted_card,
             bank_timestamp: 7.months.ago,
             card: card_1,
             account: account_1,
             amount_in_cents: -20_00
    end
    let_it_be(:old_tx_6mos) do
      create :tran,
             :posted_card,
             bank_timestamp: 6.months.ago.end_of_day,
             card: card_2,
             account: account_2,
             amount_in_cents: -10_00
    end
    let_it_be(:old_txes_5mos) do
      create_list :tran,
                  4,
                  :posted_card,
                  bank_timestamp: 5.months.ago,
                  card: card_3,
                  account: account_3,
                  amount_in_cents: -3_00
    end
    let_it_be(:old_txes_3mos) do
      create_list :tran,
                  2,
                  :posted_card,
                  bank_timestamp: 3.months.ago,
                  card: card_4,
                  account: account_4,
                  amount_in_cents: -100_00
    end
    let_it_be(:old_txes_2mos) do
      create_list :tran,
                  4,
                  :posted_card,
                  bank_timestamp: 4.months.ago,
                  card: card_1,
                  account: account_1,
                  amount_in_cents: -22_00
    end
    let_it_be(:txes_1mos) do
      create :tran,
             :posted_card,
             bank_timestamp: 1.month.ago,
             card: card_2,
             account: account_2,
             amount_in_cents: -44_00
    end
    let_it_be(:tx_this_month) do
      create :tran,
             :posted_card,
             bank_timestamp: Date.current,
             card: card_3,
             account: account_3,
             amount_in_cents: -6_00
    end
    let_it_be(:non_card_txes) do
      4.times.map do
        create :tran, account: Account.all.sample, amount_in_cents: 10_00
      end
    end

    before do
      Account
        .where.not(id: [account_1.id, account_2.id, account_3.id, account_4.id])
        .destroy_all
    end

    describe '#monthly_avg_card_volume' do
      it 'returns the average card volume per account over the past 6 months' do
        # ((1 + 4 + 2 + 4 + 1 + 1) / 6 months) / 4 accounts = 0.54
        expect(subject.monthly_avg_card_volume).to eq(0.54)
      end
    end

    describe '#monthly_avg_card_spend' do
      it 'returns the average card spend per account over the past 6 months' do
        # ((10_00 + (4 * 3_00) + (2 * 100_00) + (4 * 22_00) + 44_00 + 6_00) / 6 months) / 4 accounts => 60_00
        expect(subject.monthly_avg_card_spend).to eq 15_00
      end
    end
  end
end
