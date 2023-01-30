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
  let(:other_expense_cat) do
    Category.for_user(user).find_by(name: 'other expense')
  end
  let(:tx) do
    create(
      :tran,
      account: account,
      amount_in_cents: 10_000,
      transfer: xfer,
      category: other_expense_cat
    )
  end

  let(:transfer_cat) { Category.for_user(user).find_by(name: 'transfer') }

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

    it 'creates the category if it doesnt exist' do
      transfer_cat.destroy
      expect(tx).to receive(:update)
      expect { expect(subject.process).to_not be false }.to change {
        account.team.categories.count
      }.by(1)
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

    context 'for interest' do
      let!(:xfer) do
        create(
          :transfer,
          from: create(:internal_account),
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          recurring_transfer_id: nil,
          root_adjustment:
            create(
              :internal_adjustment,
              code: InternalAdjustment::INTEREST_DISBURSEMENT_CODE
            )
        )
      end

      describe 'standard interest' do
        it 'categorizes appropriately' do
          expect { subject.process }.to(
            change { tx.category.name }.from('other expense').to('other income')
          )
        end
      end

      describe 'VIP interest' do
        before do
          xfer.root_adjustment.update(subcode: InternalAdjustment::VIP_SUBCODE)
        end
        it 'categorizes appropriately' do
          expect { subject.process }.to(
            change { tx.category.name }.from('other expense').to('other income')
          )
        end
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

    context 'for fee adjustments' do
      let(:internal_account) { create(:internal_account) }
      let(:account) { create(:account) }
      let(:ia) do
        create(
          :internal_adjustment,
          from: internal_account,
          to: account,
          amount_in_cents: 49_99,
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

      context 'Taxes+' do
        let(:code) { Fee::PREMIUM_TAXES_FEE }

        it 'categorizes appropriately' do
          expect { subject.process }.to(
            change { tx.category.name }.from('other expense').to('taxes')
          )
        end

        it 'names appropriately' do
          expect { subject.process }.to(change { tx.name }.to('Taxes+'))
        end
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
end
