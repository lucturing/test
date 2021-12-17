require 'rails_helper'

RSpec.describe Transactions::Namer do
  let(:account) { create(:account) }
  let(:goal) { build(:goal, nickname: 'Mattress Fund') }
  let(:cp) { build(:counterparty, name: 'Bank of Kev') }
  let(:check_cp) { build(:counterparty, :check, name: 'Your Mom') }

  describe '.name_from_transfer' do
    context 'from a counterparty' do
      it 'returns the expected name for cp to goal' do
        expect(
          described_class.name_from_transfer(
            direction: :incoming,
            amount_in_cents: 1000,
            from: cp,
            to: goal
          )
        ).to eq 'added funds to Mattress Fund'
      end

      it 'returns the expected name for cp to account' do
        expect(
          described_class.name_from_transfer(
            direction: :incoming,
            amount_in_cents: 1000,
            from: cp,
            to: account
          )
        ).to eq 'added funds to Available to Spend'
      end
    end

    context 'from a goal' do
      it 'returns the expected name for goal to cp' do
        expect(
          described_class.name_from_transfer(
            direction: :outgoing,
            amount_in_cents: 1000,
            from: goal,
            to: cp
          )
        ).to eq 'sent funds to Bank of Kev'
      end

      it 'returns the expected name for goal to account' do
        expect(
          described_class.name_from_transfer(
            direction: :internal,
            amount_in_cents: 1000,
            from: goal,
            to: account
          )
        ).to eq 'moved $10.00 to Available to Spend'
      end
    end

    context 'from an account' do
      it 'returns the expected name for account to goal' do
        expect(
          described_class.name_from_transfer(
            direction: :internal,
            amount_in_cents: 1000,
            from: account,
            to: goal
          )
        ).to eq 'moved $10.00 to Mattress Fund'
      end

      it 'returns the expected name for account to cp' do
        expect(
          described_class.name_from_transfer(
            direction: :outgoing,
            amount_in_cents: 1000,
            from: account,
            to: cp
          )
        ).to eq 'sent funds to Bank of Kev'
      end

      it 'returns the expected name for account to account' do
        expect(
          described_class.name_from_transfer(
            direction: :internal,
            amount_in_cents: 1000,
            from: account,
            to: account
          )
        ).to eq 'moved $10.00 to Zeta'
      end

      it 'returns the expected name for account to check counterparty' do
        expect(
          described_class.name_from_transfer(
            direction: :outgoing,
            amount_in_cents: 1000,
            from: account,
            to: check_cp
          )
        ).to eq 'sent check to Your Mom'
      end

      it 'returns the expected name for expired check counterparty to account' do
        expect(
          described_class.name_from_transfer(
            direction: :incoming,
            amount_in_cents: 1000,
            from: account,
            to: check_cp,
            status: 'expired'
          )
        ).to eq 'Expired check — Your Mom'
      end

      it 'returns the expected name for dishonored check counterparty to account' do
        expect(
          described_class.name_from_transfer(
            direction: :incoming,
            amount_in_cents: 1000,
            from: account,
            to: check_cp,
            status: 'dishonored'
          )
        ).to eq 'Dishonored check — Your Mom'
      end
    end
  end
end
