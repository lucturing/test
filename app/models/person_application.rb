# == Schema Information
#
# Table name: person_applications
#
#  id                     :bigint           not null, primary key
#  awaiting_documentation :boolean          default(FALSE)
#  bank_client            :string           default("miser"), not null
#  initial_kyc_status     :string
#  invalidated_at         :datetime
#  kyc_model              :string           default("tp_alloy"), not null
#  kyc_status             :string
#  kyced_at               :datetime
#  submitted_at           :datetime
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  evaluation_id          :string
#  external_id            :string
#  user_id                :integer          not null
#
# Indexes
#
#  index_person_applications_on_awaiting_documentation  (awaiting_documentation)
#  index_person_applications_on_evaluation_id           (evaluation_id) UNIQUE
#  index_person_applications_on_external_id             (external_id)
#  index_person_applications_on_kyc_status              (kyc_status)
#  index_person_applications_on_user_id                 (user_id)
#
class PersonApplication < ApplicationRecord
  belongs_to :user
  has_one :kyc_datum
  has_one :documentation_request, as: :source

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }
  scope :submitted, -> { where.not(external_id: nil) }

  scope :approved,
        -> {
          submitted
            .left_joins(:kyc_datum)
            .where(
              id:
                AccountApplication
                  .where(status: Treasury::Utils::APPROVED_STATUS)
                  .select('unnest(person_application_ids)::BIGINT')
            )
            .or(submitted.left_joins(:kyc_datum).merge(::KycDatum.approved))
            .distinct
        }

  def account_application
    AccountApplication.find_by('person_application_ids @> ARRAY[?]::TEXT[]', id)
  end

  def alloy_entity_token
    kyc_datum&.alloy&.fetch('entity_token', nil)
  end
end
