require 'rails_helper'

RSpec.describe Namers::Transfers::Book do
  let(:account) { create(:account, mask: 1234) }
  let(:account2) { create(:account, mask: 6789) }
  let!(:user) { account.users.first }
  let(:xfer) do
    create(
      :transfer,
      from: account,
      to: account2,
      creator: user,
      amount_in_cents: 100_00
    )
  end
  let(:tx) { create :tran, account: account, transfer: xfer }
  let(:subject) { described_class.new(transfer: xfer, tx: tx) }

  describe '#name' do
    context 'for a paysomeone transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: account,
          to: account2,
          creator: user,
          amount_in_cents: 100_00,
          context: PaySomeone::Query::CONTEXT
        )
      end

      it 'returns the correct name when the to is an account' do
        expect(subject.name).to eq "You paid #{account2.owner_first_names}"
      end

      context 'when the tx is for the destination account' do
        let(:tx) { create :tran, account: account2, transfer: xfer }

        it 'returns the correct name' do
          expect(subject.name).to eq "#{user.first_name} paid you"
        end
      end
    end

    context 'when there is owner overlap between the two accounts' do
      let(:account2) { create(:account, owners: [user]) }

      it 'returns the correct name when the to is an account' do
        expect(
          subject.name
        ).to eq "moved $100.00 to #{user.first_name.possessive} Zeta account"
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
        ).to eq "moved $100.00 to #{user.first_name.possessive} Zeta account"
      end
    end

    context 'when there is no owner overlap between the two accounts' do
      it 'returns the correct name when the to is an account' do
        expect(
          subject.name
        ).to eq 'moved $100.00 to an external account (***6789)'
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
        ).to eq 'moved $100.00 to an external account (***6789)'
      end
    end
  end

  describe '#predictive_name' do
    let(:subject) { described_class.new(transfer: xfer) }

    context 'for a paysomeone transfer' do
      let(:xfer) do
        create(
          :transfer,
          from: account,
          to: account2,
          creator: user,
          amount_in_cents: 100_00,
          context: PaySomeone::Query::CONTEXT
        )
        it 'returns the correct name when the to is an account' do
          expect(
            subject.predictive_name
          ).to eq "Payment to #{account2.owner_first_names}"
        end
      end
    end

    context 'when there is owner overlap between the two accounts' do
      let(:account2) { create(:account, owners: [user]) }

      it 'returns the correct name when the to is an account' do
        expect(
          subject.predictive_name
        ).to eq "moving $100.00 to #{user.first_name.possessive} Zeta account"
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
          subject.predictive_name
        ).to eq "moving $100.00 to #{user.first_name.possessive} Zeta account"
      end
    end

    context 'when there is no owner overlap between the two accounts' do
      it 'returns the correct name when the to is an account' do
        expect(
          subject.predictive_name
        ).to eq 'moving $100.00 to an external account (***6789)'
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
          subject.predictive_name
        ).to eq 'moving $100.00 to an external account (***6789)'
      end
    end
  end
end
