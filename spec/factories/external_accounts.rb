# == Schema Information
#
# Table name: external_accounts
#
#  id                              :bigint           not null, primary key
#  account_type                    :string
#  apr_percentage_x_100            :integer
#  apr_type                        :string
#  balance_in_cents                :integer
#  balance_in_cents_subject_to_apr :integer
#  deleted_at                      :datetime
#  interest_charge_amount_in_cents :integer
#  is_overdue                      :boolean
#  last_data_update_at             :datetime
#  last_payment_amount_in_cents    :integer
#  last_payment_date               :date
#  last_statement_balance_in_cents :integer
#  last_statement_issue_date       :string
#  limit_in_cents                  :integer
#  linked                          :boolean
#  mask                            :string
#  minimum_payment_amount_in_cents :integer
#  name                            :string
#  next_payment_due_date           :date
#  official_name                   :string
#  plaid_access_token              :string
#  plaid_public_token              :string
#  unlinked_first_at               :datetime
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer
#  creator_id                      :integer
#  deleted_by_id                   :integer
#  original_object_id              :integer
#  plaid_id                        :string
#  plaid_institution_id            :string
#  plaid_webhook_id                :string
#
# Indexes
#
#  index_external_accounts_on_account_id          (account_id)
#  index_external_accounts_on_account_type        (account_type)
#  index_external_accounts_on_creator_id          (creator_id)
#  index_external_accounts_on_deleted_at          (deleted_at)
#  index_external_accounts_on_linked              (linked)
#  index_external_accounts_on_plaid_access_token  (plaid_access_token)
#  index_external_accounts_on_plaid_webhook_id    (plaid_webhook_id)
#
FactoryBot.define do
  factory :external_account do
    association(:account)
    association(:creator, factory: :user)
    plaid_institution_id { 'MyString' }
    plaid_access_token { 'MyString' }
    plaid_id { 'MyString' }
    plaid_public_token { 'MyString' }
    balance_in_cents { 1 }
    apr_percentage_x_100 { 1 }
    apr_type { 'MyString' }
    balance_in_cents_subject_to_apr { 1 }
    interest_charge_amount_in_cents { 1 }
    is_overdue { false }
    last_payment_amount_in_cents { 1 }
    last_payment_date { '2020-12-11' }
    last_statement_balance_in_cents { 1 }
    last_statement_issue_date { 'MyString' }
    minimum_payment_amount_in_cents { 1 }
    next_payment_due_date { Date.current + 1.week }
    plaid_webhook_id { 'MyString' }
  end
end
