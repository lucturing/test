# == Schema Information
#
# Table name: accounts
#
#  id                                 :bigint           not null, primary key
#  access_token                       :string
#  account_limit                      :bigint
#  available_balance                  :bigint
#  balance_updated_at                 :datetime
#  category                           :string           default("processing")
#  credit_api_enabled                 :boolean          default(FALSE)
#  current_balance                    :bigint
#  do_not_sync                        :boolean          default(FALSE)
#  first_processing_completed_at      :datetime
#  hidden                             :boolean          default(FALSE)
#  historical_processing_completed_at :datetime
#  last_synced_at                     :datetime
#  link_session_ids                   :text             default([]), is an Array
#  linked                             :boolean          default(FALSE), not null
#  mask                               :string
#  nickname                           :string
#  no_transactions_before             :datetime
#  old_previous_plaid_ids             :text             default([]), is an Array
#  ownership                          :string           default("personal")
#  partner_balance_viewable           :boolean          default(FALSE), not null
#  partner_transaction_viewable       :boolean          default(FALSE), not null
#  plaid_available_products           :text             default([]), is an Array
#  plaid_name                         :string
#  plaid_official_name                :string
#  plaid_primary_type                 :string
#  plaid_sub_type                     :string
#  public_token                       :string
#  shadow                             :boolean          default(FALSE)
#  system                             :boolean          default(FALSE), not null
#  transactions_updated_at            :datetime
#  unlinked_first_at                  :datetime
#  visibility                         :string           default("private")
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  institution_id                     :integer
#  old_plaid_id                       :string
#  plaid_webhook_id                   :string
#  user_id                            :integer          not null
#
# Indexes
#
#  index_accounts_on_category                            (category)
#  index_accounts_on_credit_api_enabled                  (credit_api_enabled)
#  index_accounts_on_do_not_sync                         (do_not_sync)
#  index_accounts_on_first_processing_completed_at       (first_processing_completed_at)
#  index_accounts_on_hidden                              (hidden)
#  index_accounts_on_historical_processing_completed_at  (historical_processing_completed_at)
#  index_accounts_on_institution_id                      (institution_id)
#  index_accounts_on_nickname                            (nickname)
#  index_accounts_on_old_plaid_id                        (old_plaid_id) UNIQUE
#  index_accounts_on_old_previous_plaid_ids              (old_previous_plaid_ids)
#  index_accounts_on_ownership                           (ownership)
#  index_accounts_on_plaid_available_products            (plaid_available_products)
#  index_accounts_on_plaid_name                          (plaid_name)
#  index_accounts_on_plaid_webhook_id                    (plaid_webhook_id)
#  index_accounts_on_shadow                              (shadow)
#  index_accounts_on_system                              (system)
#  index_accounts_on_unlinked_first_at                   (unlinked_first_at)
#  index_accounts_on_user_id                             (user_id)
#  index_accounts_on_visibility                          (visibility)
#

FactoryBot.define do
  factory :account do
    user_id { "" }
    pmt_ref_no { "" }
    product_id { "" }
    galileo_account_number { "" }
    cip { "MyString" }
  end
end
