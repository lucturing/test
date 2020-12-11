# == Schema Information
#
# Table name: external_accounts
#
#  id                              :bigint           not null, primary key
#  apr_percentage_x_100            :integer
#  apr_type                        :string
#  balance_in_cents                :integer
#  balance_in_cents_subject_to_apr :integer
#  interest_charge_amount_in_cents :integer
#  is_overdue                      :boolean
#  last_data_update_at             :datetime
#  last_payment_amount_in_cents    :integer
#  last_payment_date               :date
#  last_statement_balance_in_cents :integer
#  last_statement_issue_date       :string
#  minimum_payment_amount_in_cents :integer
#  next_payment_due_date           :date
#  plaid_access_token              :string
#  plaid_public_token              :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer
#  creator_id                      :integer
#  plaid_id                        :string
#  plaid_institution_id            :string
#  plaid_webhook_id                :string
#
# Indexes
#
#  index_external_accounts_on_account_id          (account_id)
#  index_external_accounts_on_creator_id          (creator_id)
#  index_external_accounts_on_plaid_access_token  (plaid_access_token)
#  index_external_accounts_on_plaid_webhook_id    (plaid_webhook_id)
#
class ExternalAccount < ApplicationRecord
  has_one :pfm_institution,
          primary_key: :plaid_institution_id, foreign_key: :plaid_id

  def logo_base64
    pfm_institution&.logo_base64
  end

  def brand_color
    pfm_institution&.primary_color
  end

  def plaid_institution_name
    pfm_institution&.name
  end
end
