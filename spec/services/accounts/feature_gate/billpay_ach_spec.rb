require 'rails_helper'

RSpec.describe Accounts::FeatureGate::BillpayAch do
  let(:account) { create :account }

  subject { described_class.new(account: account) }

  describe '#qualified' do
    context 'when account has >$1k in direct deposits' do
      let!(:txes) do
        create_list :tran,
                    3,
                    amount_in_cents: 500_00,
                    account: account,
                    direct_deposit: true
      end

      it 'is true' do
        expect(subject.qualified?).to be true
      end
    end

    context 'when account has >$1k in Zeta-originated ACH fundings over 30 days old' do
      let!(:xfer_1) do
        create :transfer,
               amount_in_cents: 250_00,
               from: create(:counterparty),
               to: account
      end
      let!(:xfer_2) do
        create :transfer,
               amount_in_cents: 751_00,
               from: create(:counterparty),
               to: account
      end
      let!(:tx_1) do
        create :tran,
               transfer: xfer_1,
               occurred_at: 60.days.ago,
               amount_in_cents: 250_00,
               account: account
      end
      let!(:tx_2) do
        create :tran,
               transfer: xfer_2,
               occurred_at: 30.days.ago,
               amount_in_cents: 751_00,
               account: account
      end

      it 'is true' do
        expect(subject.qualified?).to be true
      end
    end

    context 'when account does not have >1k in direct deposits or ACH fundings over 30 days old' do
      let(:old_xfer) do
        create :transfer,
               amount_in_cents: 999_99,
               from: create(:counterparty),
               to: account
      end

      let(:new_xfer) do
        create :transfer,
               amount_in_cents: 1000_00,
               from: create(:counterparty),
               to: account
      end

      let!(:tx_1) do
        create :tran,
               transfer: old_xfer,
               occurred_at: 30.days.ago,
               amount_in_cents: 999_99,
               account: account
      end

      let!(:tx_2) do
        create :tran,
               transfer: new_xfer,
               occurred_at: 1.week.ago,
               amount_in_cents: 1000_00,
               account: account
      end

      let!(:dir_dep) do
        create :tran,
               amount_in_cents: 999_99,
               account: account,
               direct_deposit: true
      end

      it 'is false' do
        expect(subject.qualified?).to be false
      end
    end
  end
end
