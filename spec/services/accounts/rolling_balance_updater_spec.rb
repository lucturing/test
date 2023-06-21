require 'rails_helper'

RSpec.describe Accounts::RollingBalanceUpdater do
  let!(:account) { create(:account) }

  let(:subject) { described_class.new(account: account) }

  describe '#new' do
    it 'expects an account' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#range_start' do
    it 'returns 30 for an account that hasnt had a transaction' do
      expect(account.first_transaction_at).to eq nil
      expect(subject.range_start).to eq 30.days.ago.beginning_of_day
    end

    it 'returns the number of days since funding if < 30' do
      account.update(first_transaction_at: 11.days.ago)
      expect(subject.range_start).to eq 11.days.ago.beginning_of_day
    end

    it 'returns 30 days ago if the account was funded greater than then' do
      account.update(first_transaction_at: 45.days.ago)
      expect(subject.range_start).to eq 30.days.ago.beginning_of_day
    end
  end

  describe '#process' do
    let!(:snap) do
      account.balance_snapshots.create(
        recorded_at: 1.day.ago,
        available_balance: 100_00
      )
    end
    let!(:snap2) do
      account.balance_snapshots.create(
        recorded_at: 2.day.ago,
        available_balance: 50_00
      )
    end

    it 'updates the account snapshot fields' do
      expect(account.rolling_avg_available_amount_in_cents).to eq nil
      expect { subject.process }.to change(
          account,
          :rolling_avg_available_amount_in_cents
        )
        .from(nil)
        .to(75_00)
    end

    it 'triggers a limit update on the account' do
      up = Limits::Upserter.new(limited_object: account)
      expect(up).to receive(:process).and_call_original
      expect(Limits::Upserter).to receive(:new).with(
        limited_object: account,
        context: 'risk_score_updated'
      ).and_return up
      subject.process
    end
  end
end
