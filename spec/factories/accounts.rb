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

FactoryBot.define do
  factory :account do
    user { create(:user) }
    product { create(:product) }
    account_application { create(:account_application, user: user) }

    sequence :galileo_account_number do |n|
      n
    end
  end
end
