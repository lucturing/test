require 'rails_helper'

RSpec.describe Accounts::BalancePresenter do
  let(:account) { create(:account) }
  let(:goal) do
    create(:goal, user_ids: account.user_ids, creator: account.users.first)
  end
  let(:goal2) do
    create(:goal, user_ids: account.user_ids, creator: account.users.first)
  end
  let(:subject) { described_class.new(account: account) }

  before do
    allow(account).to receive(:available_balance).and_return 100_000
    allow(goal).to receive(:balance_in_cents).and_return 50_000
    allow(goal2).to receive(:balance_in_cents).and_return 35_000
    allow(Goal).to receive(:where).with(user_ids: account.user_ids.map(&:to_s))
      .and_return([goal, goal2])
  end

  describe '#present' do
    it 'returns the expected response' do
      expect(subject.present).to eq OpenStruct.new(
           total_balance: 100_000,
           savings_balance: 85_000,
           checking_balance: 15_000,
           bill_reserve_balance: 0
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
    it 'returns the fulfilled value of the bill reserve' do
      expect(subject.bill_reserve_balance).to eq 0
    end
  end
end
