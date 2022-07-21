require 'rails_helper'

RSpec.describe Namers::Transfers::Book do
  let(:account) { create(:account) }
  let(:account2) { create(:account) }
  let!(:user) { account.users.first }
  let(:xfer) do
    create(
      :transfer,
      from: account2,
      to: account,
      creator: user,
      amount_in_cents: 10_000
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#name' do
    it 'returns the correct name when the to is an account' do
      expect(subject.name).to eq 'moved $100.00 to Zeta'
    end

    it 'returns the correct name when the to is a goal' do
      goal =
        create(
          :goal,
          nickname: 'Couch',
          account: account,
          creator: account.users.first
        )
      xfer.update(to: goal)
      expect(subject.name).to eq 'moved $100.00 to Couch'
    end
  end
end
