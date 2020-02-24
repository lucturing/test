# == Schema Information
#
# Table name: accounts
#
#  id                        :bigint           not null, primary key
#  account_number            :binary
#  account_number_iv         :binary
#  account_number_key        :binary
#  balance                   :bigint           default(0)
#  balance_without_pending   :bigint           default(0)
#  cip                       :string
#  first_card_transaction_at :datetime
#  galileo_account_number    :integer          not null
#  initially_funded_at       :datetime
#  last_four                 :integer
#  last_updated_at           :datetime
#  pending_adjustments       :bigint           default(0)
#  pending_billpay           :bigint           default(0)
#  pending_purchase          :bigint           default(0)
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_application_id    :integer          not null
#  primary_account_id        :integer
#  product_id                :integer          not null
#  user_id                   :integer          not null
#
# Indexes
#
#  index_accounts_on_account_application_id     (account_application_id)
#  index_accounts_on_first_card_transaction_at  (first_card_transaction_at)
#  index_accounts_on_galileo_account_number     (galileo_account_number)
#  index_accounts_on_last_updated_at            (last_updated_at)
#  index_accounts_on_primary_account_id         (primary_account_id)
#  index_accounts_on_user_id                    (user_id)
#

require 'rails_helper'

RSpec.describe Account, type: :model do
  let(:account) { create(:account) }

  describe '#mark_first_tranasction' do
    let(:tx) { create(:tran, account: account) }

    it 'requires an argument' do
      expect{ account.mark_first_transaction }.to raise_error ArgumentError
    end

    it 'updates the timestamp on the account' do
      expect{ account.mark_first_transaction(transaction: tx) }.to change(
        account,
        :first_card_transaction_at
      ).to(tx.occurred_at)
    end

    it 'creates an activity event in the stream' do
      account # generate it first
      expect{ account.mark_first_transaction(transaction: tx) }.to change(ActivityEvent, :count).by(1)
      evt = ActivityEvent.last
      expect(evt.user).to eq account.user
      expect(evt.event).to eq 'first_account_transaction'
      expect(evt.meta).to eq({ 'account_id' => account.id, 'transaction_id' => tx.id })
    end
  end
end
