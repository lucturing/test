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
#  creator_id                      :integer
#  deleted_by_id                   :integer
#  plaid_id                        :string
#  plaid_institution_id            :string
#  plaid_webhook_id                :string
#
# Indexes
#
#  index_external_accounts_on_account_type        (account_type)
#  index_external_accounts_on_creator_id          (creator_id)
#  index_external_accounts_on_deleted_at          (deleted_at)
#  index_external_accounts_on_linked              (linked)
#  index_external_accounts_on_plaid_access_token  (plaid_access_token)
#  index_external_accounts_on_plaid_id            (plaid_id)
#  index_external_accounts_on_plaid_webhook_id    (plaid_webhook_id)
#
class ExternalAccount < ApplicationRecord
  has_one :plaid_institution,
          primary_key: :plaid_institution_id,
          foreign_key: :external_id
  belongs_to :creator, class_name: 'User'
  has_many :bills, as: :source

  scope :not_deleted, -> { where(deleted_at: nil) }

  def plaid_client
    'zeta'
  end

  def logo_base64
    plaid_institution&.logo_base64
  end

  def brand_color
    plaid_institution&.primary_color
  end

  def plaid_institution_name
    plaid_institution&.name
  end

  def institution_name
    plaid_institution_name || 'My Account'
  end

  def update_from_source
    return false unless linked

    ExternalAccounts::Updater.new(external_account: self).update
  end

  def can_be_relinked
    return false unless plaid_access_token.present?

    !linked # cant be relinked if already linked
  end

  def flag_unlinked
    return unless linked?

    update(linked: false)
    ActivityEvent.create(
      event: Activity::ExternalAccounts::Unlinked::EVENT,
      user: creator,
      meta: {
        id:
      }
    )
  end

  def siblings
    @siblings ||= this_with_siblings.where.not(id:)
  end

  def this_with_siblings
    @this_with_siblings ||= ExternalAccount.where(plaid_access_token:)
  end
end
