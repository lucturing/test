require 'rails_helper'

RSpec.describe Accounts::FeatureGate::Wires do
  let(:account) { create :account }

  subject { described_class.new(account: account) }

  describe '#qualified' do
    context 'when account is < 90 days old' do
      it 'is false' do
        expect(subject.qualified?).to be false
      end

      context 'and has >$5k in direct deposits' do
        it 'is false' do
          expect(subject.qualified?).to be false
        end
      end

      context 'and has >$5k in Zeta-originated ACH fundings over 30 days old' do
        it 'is false' do
          expect(subject.qualified?).to be false
        end
      end
    end

    context 'when account is > 90 days old' do
      let(:account) { create :account, created_at: 91.days.ago }

      context 'and does not have >$5k in direct deposits or Zeta-originated ACH fundings over 30 days old' do
        it 'is false' do
          expect(subject.qualified?).to be false
        end
      end

      context 'and has >$5k in direct deposits' do
        let!(:dir_dep) do
          create :tran,
                 amount_in_cents: 5000_01,
                 account: account,
                 direct_deposit: true
        end

        it 'is true' do
          expect(subject.qualified?).to be true
        end
      end

      context 'and has >$5k in Zeta-originated ACH fundings over 30 days old' do
        let(:xfer) do
          create :transfer,
                 amount_in_cents: 5000_01,
                 from: create(:counterparty),
                 to: account
        end

        let!(:tx_1) do
          create :tran,
                 transfer: xfer,
                 occurred_at: 30.days.ago,
                 amount_in_cents: 5000_01,
                 account: account
        end

        it 'is true' do
          expect(subject.qualified?).to be true
        end
      end
    end
  end
end
