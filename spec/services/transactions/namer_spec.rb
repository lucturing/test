require 'rails_helper'

RSpec.describe Transactions::Namer do
  let(:account) { create(:account) }
  let(:goal) { build(:goal, nickname: 'Mattress Fund') }
  let(:cp) { build(:counterparty, name: 'Bank of Kev') }

  describe '.name_from_transfer' do
    context 'from a counterparty' do
      it 'returns the expected name for cp to goal' do
        expect(
          described_class.name_from_transfer(from: cp, to: goal)
        ).to eq 'From Bank of Kev > Mattress Fund'
      end

      it 'returns the expected name for cp to account' do
        expect(
          described_class.name_from_transfer(from: cp, to: account)
        ).to eq 'From Bank of Kev > Available to Spend'
      end
    end

    context 'from a goal' do
      it 'returns the expected name for goal to cp' do
        expect(
          described_class.name_from_transfer(from: goal, to: cp)
        ).to eq 'From Mattress Fund > Bank of Kev'
      end

      it 'returns the expected name for goal to account' do
        expect(
          described_class.name_from_transfer(from: goal, to: account)
        ).to eq 'From Mattress Fund > Available to Spend'
      end
    end

    context 'from an account' do
      it 'returns the expected name for account to goal' do
        expect(
          described_class.name_from_transfer(from: account, to: goal)
        ).to eq 'From Available to Spend > Mattress Fund'
      end

      it 'returns the expected name for account to cp' do
        expect(
          described_class.name_from_transfer(from: account, to: cp)
        ).to eq 'From Available to Spend > Bank of Kev'
      end
    end
  end
end
