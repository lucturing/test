require 'rails_helper'

RSpec.describe Accounts::RiskEvaluator do
  let(:account) { create(:account) }
  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'requires an account' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#run_assessment' do
    it 'returns the full assessment of the account risk' do
      expect(subject).to receive(:mature_account?).and_return true
      expect(subject).to receive(:recent_balance_avg).and_return 100
      expect(subject).to receive(:meets_recent_balance?).and_return false
      expect(subject).to receive(:dir_dep_sum).and_return 234
      expect(subject).to receive(:known_good_transfer_funds_sum).and_return 80
      expect(subject).to receive(:pending_good_transfer_funds_sum).and_return 20
      expect(subject).to receive(:known_good_funds_deposit_sum).and_return 314
      expect(subject).to receive(:meets_min_funding?).and_return false
      expect(subject).to receive(:derived_risk).and_return 'unknown'
      expect(subject.process).to eq(
        {
          account_maturity_passes: true,
          recent_balance_avg: 100,
          recent_balance_passes: false,
          dir_dep_sum: 234,
          known_good_transfer_funds_sum: 80,
          pending_good_transfer_funds_sum: 20,
          known_good_funds_deposit_sum: 314,
          min_funding_passes: false,
          risk_score: 'unknown'
        }
      )
    end
  end

  describe '#derived_risk' do
    it 'returns the min value if qualified' do
      expect(subject).to receive(:mature_account?).and_return true
      expect(subject).to receive(:meets_recent_balance?).and_return true
      expect(subject).to receive(:meets_min_funding?).and_return true
      expect(subject.derived_risk).to eq Accounts::RiskUpdater::LOWEST_RISK
    end

    it 'returns the standard value if not qualified' do
      expect(subject).to receive(:mature_account?).and_return true
      expect(subject).to receive(:meets_recent_balance?).and_return true
      expect(subject).to receive(:meets_min_funding?).and_return false
      expect(subject.derived_risk).to eq Accounts::RiskUpdater::STANDARD_RISK
    end
  end

  describe '#mature_account?' do
    it 'returns true if the account is over the age threshold' do
      account.update(created_at: 31.days.ago)
      expect(subject.mature_account?).to eq true
    end

    it 'returns false if the account is under the age threshold' do
      account.update(created_at: 29.days.ago)
      expect(subject.mature_account?).to eq false
    end
  end

  describe '#meets_recent_balance?' do
    it 'returns true if the balance is equal or above the threshold' do
      expect(subject).to receive(
        :recent_balance_avg
      ).and_return Accounts::RiskEvaluator::RECENT_BALANCE_THRESHOLD_IN_CENTS
      expect(subject.meets_recent_balance?).to eq true
    end

    it 'returns false if the balance is less than the threshold' do
      expect(subject).to receive(
        :recent_balance_avg
      ).and_return Accounts::RiskEvaluator::RECENT_BALANCE_THRESHOLD_IN_CENTS -
                                                1
      expect(subject.meets_recent_balance?).to eq false
    end
  end

  describe '#meets_min_funding?' do
    it 'returns true if the account funding is above the threshold' do
      expect(subject).to receive(
        :known_good_funds_deposit_sum
      ).and_return Accounts::RiskEvaluator::MIN_FUNDING_DEPOSITS
      expect(subject.meets_min_funding?).to eq true
    end

    it 'returns false if the account funding is less than the threshold' do
      expect(subject).to receive(
        :known_good_funds_deposit_sum
      ).and_return Accounts::RiskEvaluator::MIN_FUNDING_DEPOSITS - 1
      expect(subject.meets_min_funding?).to eq false
    end
  end

  describe '#known_good_funds_deposit_sum' do
    it 'returns the combination of direct deposit and good funds transfers' do
      expect(subject).to receive(:dir_dep_sum).and_return 100
      expect(subject).to receive(:known_good_transfer_funds_sum).and_return 200
      expect(subject.known_good_funds_deposit_sum).to eq 300
    end
  end

  describe '#dir_dep_sum' do
    let!(:dir_dep) { create(:tran, direct_deposit: true, account: account) }

    it 'returns the sum of all direct deposits for the account' do
      expect(subject.dir_dep_sum).to eq dir_dep.amount_in_cents
    end
  end

  context 'when transfers exist for the account across time ranges' do
    let(:cp) { create(:counterparty, creator: account.users.first) }
    let!(:good) do
      create(
        :transfer,
        from: cp,
        to: account,
        amount_in_cents: 123,
        creator: account.users.first,
        process_on: 31.days.ago,
        processed_at: 31.days.ago,
        transaction_appeared_at: 30.days.ago,
        status: 'sent'
      )
    end
    let!(:good_zeta_ach) do
      create(
        :transfer,
        from: create(:account),
        to: account,
        amount_in_cents: 555,
        creator: account.users.first,
        process_on: 31.days.ago,
        processed_at: 31.days.ago,
        transaction_appeared_at: 30.days.ago,
        status: 'sent'
      )
    end
    let!(:good_book) do
      create(
        :transfer,
        from: account,
        to: create(:goal, account: account, creator: account.users.first),
        amount_in_cents: 666,
        creator: account.users.first,
        process_on: 31.days.ago,
        processed_at: 31.days.ago,
        transaction_appeared_at: 30.days.ago,
        status: 'sent'
      )
    end
    let!(:canceled) do
      create(
        :transfer,
        from: cp,
        to: account,
        amount_in_cents: 123,
        creator: account.users.first,
        process_on: 31.days.ago,
        processed_at: 31.days.ago,
        transaction_appeared_at: 30.days.ago,
        status: 'canceled'
      )
    end
    let!(:errored) do
      create(
        :transfer,
        from: cp,
        to: account,
        amount_in_cents: 123,
        creator: account.users.first,
        process_on: 31.days.ago,
        processed_at: 31.days.ago,
        transaction_appeared_at: 30.days.ago,
        status: 'error'
      )
    end
    let!(:pending_good) do
      create(
        :transfer,
        from: cp,
        to: account,
        amount_in_cents: 234,
        creator: account.users.first,
        process_on: 5.days.ago,
        transaction_appeared_at: 5.days.ago,
        processed_at: 5.days.ago,
        status: 'sent'
      )
    end
    describe '#pending_good_transfer_funds_sum' do
      it 'returns the expected amount' do
        expect(subject.pending_good_transfer_funds_sum).to eq 234
      end
    end

    describe '#known_good_transfer_funds_sum' do
      it 'returns the expected amount' do
        expect(subject.known_good_transfer_funds_sum).to eq 123
      end
    end
  end
end
