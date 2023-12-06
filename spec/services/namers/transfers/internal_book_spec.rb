require 'rails_helper'

RSpec.describe Namers::Transfers::InternalBook do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 10_000
    )
  end
  let(:goal) do
    create(
      :goal,
      creator: user,
      account: account,
      nickname: 'Mattress',
      emoji: '💵'
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#name' do
    context 'for a credit transfer' do
      it 'returns the correct name' do
        expect(subject.name).to eq 'Moved Available to Spend > 💵 Matt'
      end
    end

    context 'for a debit transfer' do
      it 'returns the correct name' do
        xfer.update(from: goal, to: account)
        expect(subject.name).to eq 'Moved 💵 Matt > Available to Spend'
      end
    end
  end

  describe '#predictive_name' do
    context 'for a credit transfer' do
      it 'returns the correct name' do
        expect(
          subject.predictive_name
        ).to eq 'Moving Available to Spend > 💵 Matt'
      end
    end

    context 'for a debit transfer' do
      it 'returns the correct name' do
        xfer.update(from: goal, to: account)
        expect(
          subject.predictive_name
        ).to eq 'Moving 💵 Matt > Available to Spend'
      end
    end
  end
end
