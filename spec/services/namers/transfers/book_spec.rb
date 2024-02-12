require 'rails_helper'

RSpec.describe Namers::Transfers::Book do
  let(:account) { create(:account, mask: 1234) }
  let(:account2) { create(:account, :zeta_pay_eligible, mask: 6789) }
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
    context 'for a zeta_pay transfer' do
      let(:xfer) do
        create(
          :transfer,
          :zeta_pay,
          from: account,
          to: account2,
          creator: user,
          zeta_payee: user,
          amount_in_cents: 100_00
        )
      end

      it 'returns the correct name when the to is an account' do
        expect(
          subject.name
        ).to eq "#{user.first_name} paid #{account2.owner_first_names}"
      end

      context 'when the tx is for the destination account' do
        let(:tx) { create :tran, account: account2, transfer: xfer }

        it 'returns the correct name' do
          expect(subject.name).to eq "#{user.first_name} paid you"
        end
      end
    end

    context 'for a paysomeone transfer' do
      let(:xfer) do
        create(
          :transfer,
          :paysomeone,
          from: account,
          to: account2,
          creator: user,
          amount_in_cents: 100_00
        )
      end

      it 'returns the correct name when the to is an account' do
        expect(
          subject.name
        ).to eq 'Moved $100.00 to an external account (***6789)'
      end

      context 'when the tx is for the destination account' do
        let(:tx) { create :tran, account: account2, transfer: xfer }

        it 'returns the correct name' do
          expect(
            subject.name
          ).to eq 'Moved $100.00 from an external account (***1234)'
        end
      end
    end

    context 'for a credit side of the transfer' do
      let!(:tx) do
        create :tran,
               account: account2,
               transfer: xfer,
               amount_in_cents: xfer.amount_in_cents
      end
      context 'that is from a recurring transfer' do
        let(:xfer) do
          create(
            :transfer,
            from: account,
            to: account2,
            creator: user,
            amount_in_cents: 10_000,
            recurring_transfer:
              create(:recurring_transfer, frequency: 'monthly')
          )
        end

        it 'returns the correct name' do
          expect(
            subject.name
          ).to eq 'Moved $100.00 from an external account (***1234)'
        end

        context 'and the Recurring Transfer triggers automations' do
          let!(:automation) do
            create(
              :automation,
              account: account2,
              source: xfer.recurring_transfer
            )
          end

          it 'returns the correct name' do
            account2.team.update(name: 'The Wiggles')
            expect(subject.name).to eq 'Added funds to Team The Wiggles'
          end
        end
      end
    end

    context 'when there is owner overlap between the two accounts' do
      let(:account2) { create(:account, owners: [user]) }

      it 'returns the correct name when the to is an account' do
        expect(
          subject.name
        ).to eq "Moved $100.00 to #{user.first_name.possessive} Zeta account"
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
        ).to eq "Moved $100.00 to #{user.first_name.possessive} Zeta account"
      end
    end

    context 'when there is no owner overlap between the two accounts' do
      it 'returns the correct name' do
        expect(
          subject.name
        ).to eq 'Moved $100.00 to an external account (***6789)'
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
        ).to eq 'Moved $100.00 to an external account (***6789)'
      end
    end
  end

  describe '#predictive_name' do
    let(:subject) { described_class.new(transfer: xfer) }

    context 'for a paysomeone transfer' do
      let(:xfer) do
        create(
          :transfer,
          :paysomeone,
          from: account,
          to: account2,
          creator: user,
          amount_in_cents: 100_00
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
        ).to eq "Moving $100.00 to #{user.first_name.possessive} Zeta account"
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
        ).to eq "Moving $100.00 to #{user.first_name.possessive} Zeta account"
      end
    end

    context 'when there is no owner overlap between the two accounts' do
      it 'returns the correct name when the to is an account' do
        expect(
          subject.predictive_name
        ).to eq 'Moving $100.00 to an external account (***6789)'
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
        ).to eq 'Moving $100.00 to an external account (***6789)'
      end
    end
  end

  describe '#description' do
    context 'for a zeta_pay transfer' do
      let(:xfer) do
        create(
          :transfer,
          :zeta_pay,
          from: account,
          to: account2,
          creator: user,
          zeta_payee: user,
          amount_in_cents: 100_00
        )
      end

      it 'returns the correct name when the to is an account' do
        expect(
          subject.description
        ).to eq "#{user.first_name} paid #{account2.owner_first_names} using Zeta Pay."
      end

      context 'when the tx is for the destination account' do
        let(:tx) { create :tran, account: account2, transfer: xfer }

        it 'returns the correct name' do
          expect(
            subject.description
          ).to eq "#{user.first_name} paid you instantly using Zeta Pay."
        end
      end
    end

    context 'for a paysomeone transfer' do
      let(:xfer) do
        create(
          :transfer,
          :paysomeone,
          from: account,
          to: account2,
          creator: user,
          amount_in_cents: 100_00
        )
      end

      it 'returns the correct name when the to is an account' do
        expect(
          subject.description
        ).to eq 'Moved $100.00 to an external account (***6789)'
      end

      context 'when the tx is for the destination account' do
        let(:tx) { create :tran, account: account2, transfer: xfer }

        it 'returns the correct name' do
          expect(
            subject.description
          ).to eq 'Moved $100.00 from an external account (***1234)'
        end
      end
    end

    context 'when there is owner overlap between the two accounts' do
      let(:account2) { create(:account, owners: [user]) }

      it 'returns the correct name when the to is an account' do
        expect(
          subject.description
        ).to eq "Moved $100.00 to #{user.first_name.possessive} Zeta account"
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
          subject.description
        ).to eq "Moved $100.00 to #{user.first_name.possessive} Zeta account"
      end
    end

    context 'when there is no owner overlap between the two accounts' do
      it 'returns the correct name' do
        expect(
          subject.description
        ).to eq 'Moved $100.00 to an external account (***6789)'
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
          subject.description
        ).to eq 'Moved $100.00 to an external account (***6789)'
      end
    end
  end
end
