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
    create(:goal, creator: user, account: account, nickname: 'Mattress')
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#name' do
    context 'for a credit transfer' do
      it 'returns the correct name' do
        expect(subject.name).to eq 'moved $100.00 to Mattress'
      end
    end

    context 'for a debit transfer' do
      it 'returns the correct name' do
        xfer.update(from: goal, to: account)
        expect(subject.name).to eq 'moved $100.00 to Available to Spend'
      end
    end
  end
end
