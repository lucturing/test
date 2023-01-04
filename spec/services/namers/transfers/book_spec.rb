require 'rails_helper'

RSpec.describe Namers::Transfers::Book do
  let(:account) { create(:account, mask: 1234, name: 'Mad Max') }
  let(:account2) { create(:account, mask: 6789, name: 'Sad Snack') }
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
  let(:tx) { create :tran, account: account, transfer: xfer }
  let(:subject) { described_class.new(transfer: xfer, tx: tx) }

  describe '#name' do
    context 'when there is owner overlap between the two accounts' do
      let(:account2) { create(:account, owners: [user]) }

      it 'returns the correct name when the to is an account' do
        expect(subject.name).to eq "moved $100.00 to Mad Max's Zeta account"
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
        expect(subject.name).to eq "moved $100.00 to Mad Max's Zeta account"
      end
    end

    context 'when there is no owner overlap between the two accounts' do
      it 'returns the correct name when the to is an account' do
        expect(
          subject.name
        ).to eq 'moved $100.00 to an external account (***1234)'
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
        expect(
          subject.name
        ).to eq 'moved $100.00 to an external account (***1234)'
      end
    end
  end
end
