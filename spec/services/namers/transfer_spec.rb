require 'rails_helper'

RSpec.describe Namers::Transfer do
  let(:account) { create(:account, mask: 1234) }
  let(:other_owned_account) { create(:account, owners: [user], mask: 5678) }
  let(:other_unowned_account) { create(:account, mask: 9876) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:goal) do
    create(:goal, account: account, creator: user, user_ids: account.user_ids)
  end
  let(:counterparty) do
    create(
      :counterparty,
      creator: user,
      name: 'Bank',
      plaid_institution_name: 'Bank'
    )
  end
  let(:recurring_xfer) do
    create(
      :recurring_transfer,
      from: counterparty,
      to: account,
      amount_in_cents: 10_000,
      day_one: Date.current.day,
      starts_at: Date.current,
      creator: user,
      frequency: 'monthly'
    )
  end
  let(:xfer) do
    create(
      :transfer,
      from: counterparty,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      recurring_transfer_id: recurring_xfer.id
    )
  end
  let(:tx) do
    create :tran, account: account, transfer: xfer, amount_in_cents: -10_000
  end

  let(:subject) { described_class.new(source: xfer, tx: tx) }

  describe '#name' do
    context 'internal adjustments' do
      let(:internal_account) { create(:internal_account) }
      let(:ia) do
        create(
          :internal_adjustment,
          from: internal_account,
          to: account,
          amount_in_cents: 25_00,
          code: 'other'
        )
      end

      let(:xfer) do
        create(
          :transfer,
          from: internal_account,
          to: account,
          creator: user,
          amount_in_cents: 50_00,
          root_adjustment: ia
        )
      end

      it 'proxies to the IA namer' do
        namer = Namers::Transfers::InternalAdjustment.new(transfer: xfer)
        expect(namer).to receive(:name).and_call_original
        expect(Namers::Transfers::InternalAdjustment).to receive(:new).with(
          transfer: xfer,
          tx: tx
        ).and_return namer
        subject.name
      end
    end

    context 'account to Astra card transfer' do
      let(:xfer) do
        create(
          :transfer,
          :astra,
          account: account,
          amount_in_cents: 50_00,
          creator: user
        )
      end

      it 'returns the correct string' do
        expect(subject.name).to eq "Sent $50.00 to #{
             user.first_name.possessive
           } Card"
      end
    end
  end

  describe '#description' do
    context 'for an ACH' do
      it 'returns the correct string for a recurring transfer' do
        expect(
          subject.description
        ).to eq "#{user.first_name.possessive} monthly transfer from Bank to Available to Spend"
      end

      it 'returns the correct string when theres no recurring' do
        xfer.update(recurring_transfer_id: nil)
        expect(
          subject.description
        ).to eq "#{user.first_name.possessive} transfer from Bank to Available to Spend"
      end

      it 'uses the correct possessive' do
        user.update(first_name: 'Jess')
        expect(
          subject.description
        ).to eq "Jess' monthly transfer from Bank to Available to Spend"
      end
    end

    context 'internal ACH (ZETA_BOOK)' do
      let(:xfer) do
        create(
          :transfer,
          from: from_account,
          to: to_account,
          creator: user,
          amount_in_cents: 10_000,
          recurring_transfer_id:
            create(
              :recurring_transfer,
              from: from_account,
              to: to_account,
              amount_in_cents: 10_000,
              day_one: Date.current.day,
              starts_at: Date.current,
              creator: user,
              frequency: 'monthly'
            ).id
        )
      end

      context 'there is ownership overlap between the two parties' do
        let(:from_account) { other_owned_account }
        let(:to_account) { account }

        context 'transaction is a credit' do
          let(:tx) do
            create :tran,
                   account: account,
                   transfer: xfer,
                   amount_in_cents: 10_000
          end

          it 'returns the correct string for a recurring transfer' do
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} monthly transfer from #{user.first_name.possessive} Zeta account"
          end

          it 'returns the correct string when theres no recurring' do
            xfer.update(recurring_transfer_id: nil)
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} transfer from #{user.first_name&.possessive} Zeta account"
          end

          it 'uses the correct possessive' do
            user.update(first_name: 'Jess')
            expect(
              subject.description
            ).to eq "Jess' monthly transfer from #{user.first_name&.possessive} Zeta account"
          end
        end

        context 'transaction is a debit' do
          let(:tx) do
            create :tran,
                   account: other_owned_account,
                   transfer: xfer,
                   amount_in_cents: -10_000
          end

          it 'returns the correct string for a recurring transfer' do
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} monthly transfer to #{account.owner_first_names.possessive} Zeta account"
          end

          it 'returns the correct string when theres no recurring' do
            xfer.update(recurring_transfer_id: nil)
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} transfer to #{account.owner_first_names.possessive} Zeta account"
          end

          it 'uses the correct possessive' do
            user.update(first_name: 'Jess')
            expect(
              subject.description
            ).to eq "Jess' monthly transfer to #{account.owner_first_names.possessive} Zeta account"
          end
        end
      end

      context 'there is no ownership overlap between the two parties' do
        let(:from_account) { other_unowned_account }
        let(:to_account) { account }

        context 'transaction is a credit' do
          let(:tx) do
            create :tran,
                   account: account,
                   transfer: xfer,
                   amount_in_cents: 10_000
          end

          it 'returns the correct string for a recurring transfer' do
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} monthly transfer from an external account (***9876)"
          end

          it 'returns the correct string when theres no recurring' do
            xfer.update(recurring_transfer_id: nil)
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} transfer from an external account (***9876)"
          end

          it 'uses the correct possessive' do
            user.update(first_name: 'Jess')
            expect(
              subject.description
            ).to eq "Jess' monthly transfer from an external account (***9876)"
          end
        end

        context 'transaction is a debit' do
          let(:tx) do
            create :tran,
                   account: other_owned_account,
                   transfer: xfer,
                   amount_in_cents: -10_000
          end

          it 'returns the correct string for a recurring transfer' do
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} monthly transfer to an external account (***1234)"
          end

          it 'returns the correct string when theres no recurring' do
            xfer.update(recurring_transfer_id: nil)
            expect(
              subject.description
            ).to eq "#{user.first_name.possessive} transfer to an external account (***1234)"
          end

          it 'uses the correct possessive' do
            user.update(first_name: 'Jess')
            expect(
              subject.description
            ).to eq "Jess' monthly transfer to an external account (***1234)"
          end
        end
      end
    end
  end

  describe '#from_name' do
    it 'returns the expected name for a counterparty' do
      expect(subject.from_name).to eq counterparty.plaid_institution_name
    end

    it 'returns the expected name for a goal' do
      xfer.from = goal
      xfer.to = counterparty
      expect(subject.from_name).to eq goal.nickname
    end

    it 'returns the expected name for the root account' do
      xfer.from = account
      xfer.to = counterparty
      expect(subject.from_name).to eq 'Available to Spend'
    end
  end

  describe '#to_name' do
    it 'returns Zeta for multiple disbursements' do
      xfer.disbursements.create(
        effects: [
          { to_id: account.id, to_type: 'Account', amount_in_cents: 100 },
          { to_id: account.id, to_type: 'Account', amount_in_cents: 150 }
        ]
      )
      expect(subject.to_name).to eq 'Zeta'
    end

    it 'returns the expected name for a counterparty' do
      xfer.from = account
      xfer.to = counterparty
      expect(subject.to_name).to eq counterparty.plaid_institution_name
    end

    it 'returns the expected name for a goal' do
      xfer.from = counterparty
      xfer.to = goal
      expect(subject.to_name).to eq goal.nickname
    end

    it 'returns the expected name for the root account' do
      xfer.from = counterparty
      xfer.to = account
      expect(subject.to_name).to eq 'Available to Spend'
    end

    context 'for a credit transfer to a goal as a single disbursement' do
      it 'returns the correct name' do
        xfer.disbursements.destroy_all
        goal =
          create(
            :goal,
            creator: xfer.creator,
            user_ids: [xfer.creator_id],
            nickname: 'My Goal'
          )
        disb =
          xfer.disbursements.create!(
            effects: [{ to_id: goal.id, to_type: 'Goal' }],
            creator: xfer.creator
          )
        expect(subject.to_name).to eq 'My Goal'
      end
    end
  end
end
