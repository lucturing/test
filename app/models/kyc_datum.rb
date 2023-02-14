# == Schema Information
#
# Table name: kyc_data
#
#  id                    :bigint           not null, primary key
#  alloy                 :jsonb
#  alloy_full            :jsonb
#  apply_true            :string
#  external_created_at   :datetime
#  external_updated_at   :datetime
#  middesk               :jsonb
#  middesk_full          :jsonb
#  outcome               :string
#  outcome_reasons       :text             default([]), is an Array
#  processed_at          :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  external_id           :string
#  object_id             :string
#  person_application_id :integer
#
# Indexes
#
#  index_kyc_data_on_external_id            (external_id) UNIQUE
#  index_kyc_data_on_object_id              (object_id) UNIQUE
#  index_kyc_data_on_person_application_id  (person_application_id)
#
class KycDatum < ApplicationRecord
  APPROVED = 'Approved'
  DENIED = 'Denied'
  MANUAL_REVIEW = 'Manual Review'

  belongs_to :person_application, optional: true
  has_one :user, through: :person_application

  scope :denied, -> { where(outcome: 'Denied') }

  scope :denied, -> { where(outcome: DENIED) }
  scope :approved, -> { where(outcome: APPROVED) }

  after_create :update_fraud

  def denied?
    outcome == DENIED
  end

  def approved?
    outcome == APPROVED
  end

  def manual_review?
    outcome_is_manual_review? && account_app_is_in_manual_review?
  end

  def denied?
    outcome.present? && outcome.match?(/denied/i)
  end

  private

  def outcome_is_manual_review?
    outcome.present? && outcome.match?(/manual review/i)
  end

  def account_app_is_in_manual_review?
    return false if person_application.blank?

    account_apps =
      AccountApplication.not_archived.where(
        "person_application_ids @> '{?}'",
        person_application_id
      )
    account_apps.any? { |app| app.status == 'manual_review' }
  end

  def update_fraud
    return unless person_application
    Notifications::Event.instrument(
      Notifications::Event::FRAUD_DATA_UPDATE,
      user_id: person_application.user_id
    )
  end
end
