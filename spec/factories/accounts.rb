# == Schema Information
#
# Table name: accounts
#
#  id                                 :bigint           not null, primary key
#  access_token                       :string
#  access_token_at_close              :string
#  account_limit                      :bigint
#  available_balance                  :bigint
#  balance_updated_at                 :datetime
#  category                           :string           default("processing")
#  closed_at                          :datetime
#  credit_api_enabled                 :boolean          default(FALSE)
#  current_balance                    :bigint
#  do_not_sync                        :boolean          default(FALSE)
#  first_processing_completed_at      :datetime
#  historical_processing_completed_at :datetime
#  linked                             :boolean          default(FALSE), not null
#  mask                               :string
#  nickname                           :string
#  no_transactions_before             :datetime
#  offline                            :boolean          default(FALSE)
#  offlined_at                        :datetime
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
#  unlinked_at                        :datetime
#  visibility                         :string           default("private")
#  created_at                         :datetime         not null
#  updated_at                         :datetime         not null
#  institution_id                     :integer
#  plaid_webhook_id                   :string
#  promoted_to_account_id             :integer
#  user_id                            :integer          not null
#
# Indexes
#
#  index_accounts_on_access_token_at_close               (access_token_at_close)
#  index_accounts_on_category                            (category)
#  index_accounts_on_closed_at                           (closed_at)
#  index_accounts_on_credit_api_enabled                  (credit_api_enabled)
#  index_accounts_on_do_not_sync                         (do_not_sync)
#  index_accounts_on_first_processing_completed_at       (first_processing_completed_at)
#  index_accounts_on_historical_processing_completed_at  (historical_processing_completed_at)
#  index_accounts_on_institution_id                      (institution_id)
#  index_accounts_on_nickname                            (nickname)
#  index_accounts_on_offline                             (offline)
#  index_accounts_on_offlined_at                         (offlined_at)
#  index_accounts_on_ownership                           (ownership)
#  index_accounts_on_plaid_available_products            (plaid_available_products)
#  index_accounts_on_plaid_name                          (plaid_name)
#  index_accounts_on_plaid_webhook_id                    (plaid_webhook_id)
#  index_accounts_on_shadow                              (shadow)
#  index_accounts_on_system                              (system)
#  index_accounts_on_unlinked_at                         (unlinked_at)
#  index_accounts_on_user_id                             (user_id)
#  index_accounts_on_visibility                          (visibility)
#

FactoryBot.define do
  factory :account do
    sequence :tp_id do |n|
      "tp_#{n}"
    end
    status { 'submitted' }
    mask { 1111 }
    after(:build) do |a|
      owners = [
        create(:user, pfm_user: create(:pfm_user)),
        create(:user, pfm_user: create(:pfm_user))
      ]
      a.account_application =
        create(:account_application, user_ids: owners.map(&:id))
    end

    after(:create) do |a|
      a.account_application.users.map do |owner|
        a.account_ownerships <<
          create(:account_ownership, user: owner, account: a)
      end
    end
  end
end
