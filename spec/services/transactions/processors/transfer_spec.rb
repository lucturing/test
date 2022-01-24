require 'rails_helper'

RSpec.describe Transactions::Processors::Transfer do
  let(:account) { create(:account) }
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
  let(:check_xfer) do
    create(
      :transfer,
      to: check_cp,
      from: account,
      creator: user,
      amount_in_cents: 30_000,
      recurring_transfer_id: nil
    )
  end
  let(:other_expense_cat) { user.categories.find_by(name: 'other expense') }
  let(:tx) do
    create(
      :tran,
      account: account,
      amount_in_cents: 10_000,
      transfer: xfer,
      category: other_expense_cat
    )
  end

  let(:transfer_cat) { user.categories.find_by(name: 'transfer') }

  let(:subject) { described_class.new(category: nil, tx: tx) }

  before { user.pfm_user.update(first_name: 'Kevin') }

  describe '#new' do
    it 'requires an account and tx arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(account: account)
      }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'does nothing if the transfer is a book' do
      expect(xfer).to receive(:provider).and_return 'zeta_book'
      expect(tx).to_not receive(:update)
      expect(subject.process).to eq false
    end

    it 'does nothing if the transfer doesnt actually exist' do
      tx.update(transfer_id: nil)
      expect(tx).to_not receive(:update)
      expect(subject.process).to eq false
    end

    it 'does nothing if the category doesnt exist' do
      transfer_cat.destroy
      expect(tx).to_not receive(:update)
      expect(subject.process).to eq false
    end

    it 'updates the category' do
      expect(tx.category_id).to_not eq transfer_cat.id
      subject.process
      expect(tx.category_id).to eq transfer_cat.id
    end

    it 'updates the original_category' do
      tx.update(original_category: 'bleh')
      subject.process
      expect(tx.original_category).to eq other_expense_cat.name
    end

    it 'updates the original name' do
      expect(tx.original_name).to_not eq 'Hi kev'
      tx.update(name: 'Hi kev')
      subject.process
      expect(tx.original_name).to eq 'Hi kev'
    end

    it 'updates the original description' do
      expect(tx.original_description).to_not eq 'Hi kev'
      tx.update(description: 'Hi kev')
      subject.process
      expect(tx.original_description).to eq 'Hi kev'
    end

    it 'updates the name and description' do
      expect(subject).to receive(:name).at_least(1).times.and_return 'Hi'
      expect(subject).to receive(:description).and_return 'Kev'
      subject.process
      expect(tx.name).to eq 'Hi'
      expect(tx.description).to eq 'Kev'
    end

    context 'for recurring xfers' do
      it 'updates the recurring transfer frequency' do
        expect { subject.process }.to(
          change { tx.recurring_transfer_frequency }.from(nil).to('monthly')
        )
      end
    end

    context 'for one-time xfers' do
      let(:xfer) do
        create(
          :transfer,
          from: counterparty,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          recurring_transfer_id: nil
        )
      end

      it 'leaves the recurring transfer frequency as nil' do
        expect { subject.process }.to_not(
          change { tx.recurring_transfer_frequency }.from(nil)
        )
      end
    end

    context 'for referral-related internal adjustments' do
      let(:internal_account) { create(:internal_account) }
      let(:account) { create(:account) }
      let(:ia) do
        create(
          :internal_adjustment,
          from: internal_account,
          to: account,
          amount_in_cents: 25_00,
          code: code
        )
      end

      let(:xfer) do
        create(
          :transfer,
          from: internal_account,
          to: account,
          creator: create(:user),
          amount_in_cents: 25_00,
          root_adjustment: ia
        )
      end

      context 'referral (referred account)' do
        let!(:log) { create :referral_log, referred_account: account }
        let(:code) { Referrals::Payout::REFERRED_CODE }
        before { ia.update(source: log) }

        it 'associates the referral log to the transaction correctly' do
          expect { subject.process }.to(
            change { log.reload.referred_payout_transaction }.from(nil).to(tx)
          )
        end
      end

      context 'referral (referrer account)' do
        let!(:log) do
          create :referral_log,
                 referral_link:
                   create(:referral_link, owner: account.users.last)
        end
        let(:code) { Referrals::Payout::REFERRER_CODE }

        before { ia.update(source: log) }

        it 'associates the referral log to the transaction correctly' do
          expect { subject.process }.to(
            change { log.reload.referrer_payout_transaction }.from(nil).to(tx)
          )
        end
      end
    end
  end

  describe '#name' do
    context 'internal adjustment' do
      let(:internal_account) { create(:internal_account) }
      let(:account) { create(:account) }
      let(:ia) do
        create(
          :internal_adjustment,
          from: internal_account,
          to: account,
          amount_in_cents: 25_00,
          code: code
        )
      end

      let(:xfer) do
        create(
          :transfer,
          from: internal_account,
          to: account,
          creator: create(:user),
          amount_in_cents: 25_00,
          root_adjustment: ia
        )
      end

      context 'interest' do
        let(:code) { 'interest_disbursement' }

        it 'returns the correct name' do
          expect(subject.name).to eq InternalAdjustment::INTEREST_TX_NAME
        end
      end

      context 'wire fee return' do
        let(:code) { 'wire_return' }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Zeta Wire Fee Return'
        end
      end

      context 'other deposit' do
        let(:code) { 'other' }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Zeta Deposit'
        end
      end

      context 'other fee' do
        let(:code) { 'other' }
        let(:ia) do
          create(
            :internal_adjustment,
            to: internal_account,
            from: account,
            amount_in_cents: 25_00,
            code: code
          )
        end
        let(:xfer) do
          create(
            :transfer,
            to: internal_account,
            from: account,
            creator: create(:user),
            amount_in_cents: 25_00,
            root_adjustment: ia
          )
        end

        it 'returns the correct name' do
          expect(subject.name).to eq 'Zeta Fee'
        end
      end

      context 'wire fee' do
        let(:code) { 'wire_fee' }

        it 'returns the correct name' do
          expect(subject.name).to eq 'Zeta Wire Fee'
        end
      end

      context 'referral (referred account)' do
        let(:code) { Referrals::Payout::REFERRER_CODE }
        let!(:log) { create :referral_log, referred_account: account }

        before { ia.update(source: log) }

        it 'returns the correct name' do
          expect(
            subject.name
          ).to eq "Referral bonus from #{log.referral_link.owner.first_name}"
        end
      end

      context 'referral (referrer account)' do
        let(:code) { Referrals::Payout::REFERRER_CODE }
        let!(:log) { create :referral_log, referred_account: create(:account) }

        before { ia.update(source: log) }

        it 'returns the correct name' do
          expect(
            subject.name
          ).to eq "Referral bonus: #{log.referred_account.users.map(&:first_name).join(' & ')}"
        end
      end
    end

    context 'paysomeone' do
      it 'returns the correct name' do
        counterparty.update(
          context: 'paysomeone',
          plaid_institution_name: nil,
          name: 'Larry Landlord'
        )
        tx.update(amount_in_cents: -10_000)
        xfer.update(context: 'paysomeone', from: account, to: counterparty)
        expect(subject.name).to eq 'sent funds to Larry Landlord'
      end

      it 'returns the correct name for a check' do
        counterparty.update(
          context: 'paysomeone',
          plaid_institution_name: nil,
          payment_method: :check,
          name: 'Larry Landlord'
        )
        tx.update(amount_in_cents: -10_000)
        xfer.update(context: 'paysomeone', from: account, to: counterparty)
        expect(subject.name).to eq 'sent check to Larry Landlord'
      end

      it 'returns the correct name for an expired check' do
        counterparty.update(
          context: 'paysomeone',
          plaid_institution_name: nil,
          payment_method: :check,
          name: 'Larry Landlord'
        )
        tx.update(amount_in_cents: 10_000)
        xfer.update(
          context: 'paysomeone',
          status: 'expired',
          from: account,
          to: counterparty
        )
        expect(subject.name).to eq 'Expired check — Larry Landlord'
      end

      it 'returns the correct name for a dishonored check' do
        counterparty.update(
          context: 'paysomeone',
          plaid_institution_name: nil,
          payment_method: :check,
          name: 'Larry Landlord'
        )
        tx.update(amount_in_cents: 10_000)
        xfer.update(
          context: 'paysomeone',
          status: 'dishonored',
          from: account,
          to: counterparty
        )
        expect(subject.name).to eq 'Dishonored check — Larry Landlord'
      end
    end

    context 'ach' do
      context 'for a credit transfer' do
        it 'returns the correct name' do
          expect(subject.name).to eq 'added funds to Available to Spend'
        end
      end

      context 'for a debit transfer' do
        it 'returns the correct name' do
          tx.update(amount_in_cents: -10_000)
          xfer.update(from: account, to: counterparty)
          expect(subject.name).to eq 'sent funds to Bank'
        end
      end
    end
  end

  describe '#description' do
    it 'returns the correct string for a recurring transfer' do
      expect(
        subject.description
      ).to eq "Kevin's monthly transfer from Bank to Available to Spend"
    end

    it 'returns the correct string when theres no recurring' do
      xfer.update(recurring_transfer_id: nil)
      expect(
        subject.description
      ).to eq "Kevin's transfer from Bank to Available to Spend"
    end

    it 'uses the correct possessive' do
      user.pfm_user.update(first_name: 'Jess')
      expect(
        subject.description
      ).to eq "Jess' monthly transfer from Bank to Available to Spend"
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
