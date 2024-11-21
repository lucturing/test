# == Schema Information
#
# Table name: person_applications
#
#  id                     :bigint           not null, primary key
#  awaiting_documentation :boolean          default(FALSE)
#  bank_client            :string           default("miser"), not null
#  initial_kyc_status     :string
#  invalidated_at         :datetime
#  kyc_entity_token       :string
#  kyc_evaluation_token   :string
#  kyc_journey_status     :string
#  kyc_journey_token      :string
#  kyc_model              :string           default("tp_alloy"), not null
#  kyc_required           :boolean          default(TRUE)
#  kyc_status             :string
#  kyced_at               :datetime
#  submitted_at           :datetime
#  submitted_payload      :jsonb            not null
#  user_type              :string           default("User"), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  external_id            :string
#  identity_id            :string
#  kyced_parent_id        :integer
#  user_id                :integer          not null
#
# Indexes
#
#  index_person_applications_on_awaiting_documentation  (awaiting_documentation)
#  index_person_applications_on_external_id             (external_id)
#  index_person_applications_on_identity_id             (identity_id)
#  index_person_applications_on_kyc_entity_token        (kyc_entity_token)
#  index_person_applications_on_kyc_evaluation_token    (kyc_evaluation_token) UNIQUE
#  index_person_applications_on_kyc_journey_token       (kyc_journey_token)
#  index_person_applications_on_kyc_status              (kyc_status)
#  index_person_applications_on_user_id_and_user_type   (user_id,user_type)
#
class PersonApplication < ApplicationRecord
  APPROVED_STATUS = 'approved'
  DENIED_STATUS = 'denied'
  MANUAL_REVIEW_STATUS = 'manual_review'

  belongs_to :user, polymorphic: true # Can be user or companion
  belongs_to :kyced_parent, class_name: 'PersonApplication', optional: true
  has_one :kyc_datum
  has_one :documentation_request, as: :source
  has_one :documentation_conversation,
          through: :documentation_request,
          source: :conversation
  has_many :account_person_applications
  has_many :account_applications, through: :account_person_applications

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }

  scope :valid, -> { where(invalidated_at: nil) }
  scope :submitted, -> { where.not(external_id: nil) }

  # any app not submitted for KYC yet, or that is approved is re-usable
  # if not invalidated
  scope :usable, -> { valid.where(kyc_status: ['approved', nil]) }
  scope :approved, -> { where(kyc_status: 'approved') }
  scope :denied, -> { where(kyc_status: 'denied') }
  scope :manual_review, -> { where(kyc_status: 'manual_review') }
  scope :valid, -> { where(invalidated_at: nil) }

  after_save :unset_kyc_required, if: :saved_change_to_kyc_status?
  after_save :archive_conversation, if: :saved_change_to_kyc_status?

  validates :user_type, presence: true, inclusion: { in: %w[User Companion] }

  def alloy_entity_token
    kyc_entity_token || kyc_datum&.alloy&.fetch('entity_token', nil)
  end

  def invalidate
    update(invalidated_at: Time.current) unless invalidated_at
  end

  def unset_kyc_required
    update(kyc_required: false) if kyc_status.in?(
      [
        APPROVED_STATUS,
        DENIED_STATUS,
        MANUAL_REVIEW_STATUS
      ]
    )
  end

  def archive_conversation
    return if kyc_status == MANUAL_REVIEW_STATUS

    Kyc::ManualReview::ConversationArchiver.new(
      doc_req: self
    ).process
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: bank_client)
  end

  def denied?
    kyc_status == DENIED_STATUS
  end

  def manual_review?
    kyc_status == MANUAL_REVIEW_STATUS
  end

  def approved?
    kyc_status == APPROVED_STATUS
  end

  def evaluations?
    kyc_model.in?([Alloy::Utils::ZETA_MODEL, Alloy::Utils::TP_MODEL])
  end

  def companion?
    kyc_model.in?(
      [Alloy::Utils::COMPANION_MINOR_MODEL, Alloy::Utils::COMPANION_ADULT_MODEL]
    )
  end

  def kyc_creator
    @kyc_creator ||=
      (
        if evaluations?
          PersonApplications::Kyc::Evaluations::Creator
        else
          PersonApplications::Kyc::Journeys::Creator
        end
      ).new(person_application: self)
  end

  def kyc_updater
    @kyc_creator ||=
      (
        if evaluations?
          PersonApplications::Kyc::Evaluations::Updater
        else
          PersonApplications::Kyc::Journeys::Updater
        end
      ).new(person_application: self)
  end
end
