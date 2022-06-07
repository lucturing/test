# == Schema Information
#
# Table name: subaccounts
#
#  id                           :bigint           not null, primary key
#  archived_at                  :datetime
#  autosave_after_completed     :boolean          default(FALSE)
#  balance_in_cents             :integer          default(0)
#  balance_in_cents_at_close    :integer
#  completed_at                 :datetime
#  emoji                        :string
#  funded_full_at               :datetime
#  funded_half_at               :datetime
#  funded_quarter_at            :datetime
#  funded_three_quarters_at     :datetime
#  nickname                     :string           not null
#  positions                    :jsonb            not null
#  purpose                      :string           not null
#  skip_milestone_notifications :boolean          default(FALSE)
#  soft_archived_at             :datetime
#  target_amount_in_cents       :integer
#  target_date                  :date
#  type                         :string
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  account_id                   :integer          not null
#  archiver_id                  :integer
#  bill_id                      :bigint
#  creator_id                   :integer          not null
#
# Indexes
#
#  index_subaccounts_on_account_id        (account_id)
#  index_subaccounts_on_archived_at       (archived_at)
#  index_subaccounts_on_bill_id           (bill_id)
#  index_subaccounts_on_completed_at      (completed_at)
#  index_subaccounts_on_soft_archived_at  (soft_archived_at)
#  index_subaccounts_on_target_date       (target_date)
#

require 'rails_helper'

RSpec.describe Subaccount, type: :model do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:account) { user.accounts.last }
  let(:partner) { user.partner }
  let(:subaccount) { create(:subaccount, account: account, creator: user) }

  describe '#balance_in_cents' do
    context 'with no ledger items' do
      it 'returns a balance of 0' do
        expect(subaccount.balance_in_cents).to eq 0
      end
    end

    context 'with ledger items' do
      let!(:item) do
        create(
          :ledger_item,
          credit_amount_in_cents: 550,
          ending_balance_in_cents: 550,
          subaccount: subaccount,
          source: create(:tran)
        )
      end

      it 'returns the expected balance' do
        expect(subaccount.balance_in_cents).to eq 550
      end
    end
  end

  describe '#can_transfer_to?' do
    it 'returns true if the subaccount belongs to the same users' do
      subaccount2 = create(:subaccount, account: account, creator: user)
      expect(subaccount.can_transfer_to?(subaccount2)).to eq true
    end

    it 'returns true if the subaccount belongs to the same users in a different order' do
      subaccount2 = create(:subaccount, account: account, creator: partner)
      expect(subaccount.can_transfer_to?(subaccount2)).to eq true
    end

    it 'returns false if the subaccount doesnt belong to the same users' do
      partner.account_ownerships.destroy_all
      subaccount2 =
        create(:subaccount, creator: user, account: create(:account))
      expect(subaccount.can_transfer_to?(subaccount2)).to eq false
    end
  end
end
