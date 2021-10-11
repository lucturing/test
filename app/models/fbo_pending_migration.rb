# == Schema Information
#
# Table name: fbo_pending_migrations
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  completed_at             :datetime
#  date_of_birth            :string
#  mailing_city             :string
#  mailing_state            :string
#  mailing_street_address_1 :string
#  mailing_street_address_2 :string
#  mailing_zipcode          :string
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string
#  status                   :string           default("unstarted"), not null
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  user_id                  :bigint
#
# Indexes
#
#  index_fbo_pending_migrations_on_user_id  (user_id)
#
class FboPendingMigration < ApplicationRecord
  RESIDENTIAL_ADDRESS_FIELDS = %w[
    city
    state
    street_address_1
    street_address_2
    zipcode
  ]

  MAILING_ADDRESS_FIELDS = %w[
    mailing_city
    mailing_state
    mailing_street_address_1
    mailing_street_address_2
    mailing_zipcode
  ]

  attribute :status, :string, default: 'unstarted'
  enum status: {
         unstarted: 'unstarted',
         account_creation_error: 'account_creation_error',
         started: 'started',
         card_activated: 'card_activated',
         settings_started: 'settings_started',
         settings_completed: 'settings_completed',
         settings_error: 'settings_error',
         funding_started: 'funding_started',
         funding_completed: 'funding_completed',
         funding_error: 'funding_error',
         partner_funding_started: 'partner_funding_started',
         partner_funding_completed: 'partner_funding_completed',
         partner_funding_error: 'partner_funding_error',
         move_money_started: 'move_money_started',
         move_money_completed: 'move_money_completed',
         move_money_error: 'move_money_error',
         completed: 'completed',
         partner_completed: 'partner_completed'
       }
  belongs_to :user
  belongs_to :account

  after_commit :mark_opt_in_complete, if: :should_mark_opt_in_complete?

  def address_fields
    residential_address.merge(mailing_address)
  end

  def incomplete?
    !fully_complete?
  end

  def fully_complete?
    completed? || partner_completed?
  end

  def opt_in_complete?
    ssn_token.present? && ssn_last_4.present?
  end

  def information_updated?
    residential_address_updated? || mailing_address_updated?
  end

  def mark_opt_in_complete
    update!(completed_at: Time.current)
    if user.partner&.fbo_pending_migration&.completed_at.present?
      FboMigration::AccountCreatorJob.perform_later(
        account_id: user.accounts.miser.first&.id
      )
    end
  end

  private

  def residential_address
    if residential_address_updated?
      self.slice(*RESIDENTIAL_ADDRESS_FIELDS).symbolize_keys
    else
      user.profile.slice(*RESIDENTIAL_ADDRESS_FIELDS).symbolize_keys
    end
  end

  def mailing_address
    if mailing_address_updated?
      self.slice(*MAILING_ADDRESS_FIELDS).symbolize_keys
    else
      user.profile.slice(*MAILING_ADDRESS_FIELDS).symbolize_keys
    end
  end

  def residential_address_updated?
    fields_changed_from_profile? RESIDENTIAL_ADDRESS_FIELDS
  end

  def mailing_address_updated?
    fields_changed_from_profile? MAILING_ADDRESS_FIELDS
  end

  def fields_changed_from_profile?(fields)
    existing = user.profile.attributes.slice(*fields)
    migrated = attributes.slice(*fields)
    migrated.compact.present? && existing != migrated
  end

  def should_mark_opt_in_complete?
    completed_at.blank? && opt_in_complete?
  end
end
