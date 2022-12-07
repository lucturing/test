# == Schema Information
#
# Table name: account_applications
#
#  id                              :bigint           not null, primary key
#  account_type                    :string           default("joint"), not null
#  archived_at                     :datetime
#  automatically_issue_cards       :boolean          default(FALSE), not null
#  bank_client                     :string           default("miser"), not null
#  cx_notified_at                  :datetime
#  demo                            :boolean          default(FALSE), not null
#  final_decisioned_at             :datetime
#  idempotency_key                 :string           not null
#  kyc_status                      :jsonb            not null
#  manual_review_mailers_sent_at   :datetime
#  original_status                 :string
#  person_application_ids          :text             default([]), not null, is an Array
#  product                         :string           not null
#  response                        :string
#  response_status_code            :string
#  response_timestamp              :datetime
#  send_manual_review_reminders_on :date
#  skip_notifications              :boolean          default(FALSE)
#  status                          :string           default("pending"), not null
#  user_ids                        :text             is an Array
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer
#  archiver_id                     :integer
#  team_id                         :integer
#  tp_id                           :string
#
# Indexes
#
#  index_account_applications_on_account_id                       (account_id)
#  index_account_applications_on_archived_at                      (archived_at)
#  index_account_applications_on_demo                             (demo)
#  index_account_applications_on_idempotency_key                  (idempotency_key) UNIQUE
#  index_account_applications_on_original_status                  (original_status)
#  index_account_applications_on_person_application_ids           (person_application_ids) USING gin
#  index_account_applications_on_product                          (product)
#  index_account_applications_on_send_manual_review_reminders_on  (send_manual_review_reminders_on)
#  index_account_applications_on_status                           (status)
#  index_account_applications_on_user_ids                         (user_ids) USING gin
#

class AccountApplication < ApplicationRecord
  ORIGINAL_STATUS_OPTS = [
    Treasury::Utils::REJECTED_STATUS,
    Treasury::Utils::MANUAL_REVIEW,
    Treasury::Utils::APPROVED_STATUS
  ]

  PRODUCT = 'personal_checking'

  enum account_type: {
         individual: Account::INDIVIDUAL_TYPE,
         joint: Account::JOINT_TYPE
       }

  has_one :account
  belongs_to :archiver, class_name: 'Admin', optional: true
  belongs_to :team, optional: true
  delegate :profile, to: :user

  scope :not_demo, -> { where(demo: false) }
  scope :not_archived, -> { where(archived_at: nil) }

  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }

  before_create :set_idempotency_key
  after_commit :update_user_trackers

  def update_user_trackers
    segments = []
    if saved_change_to_account_id? || saved_change_to_status?
      users.map do |u|
        Users::HiveSubscribeJob
          .set(wait_until: 1.minute.from_now)
          .perform_later(id: u.id, segments: ['all'])
      end
    end
  end

  def archive(by:)
    return false if archived_at
    return false if account.present?
    update(
      archived_at: Time.now.utc,
      archiver: by,
      idempotency_key: idempotency_key + "-archived-#{Time.now.utc.to_i}"
    )
  end

  def person_applications
    @person_applications ||= PersonApplication.where(id: person_application_ids)
  end

  def documentation_requests
    @documentation_requests ||=
      DocumentationRequest.where(source: person_applications)
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: bank_client)
  end

  def users
    User.where(id: user_ids)
  end

  def update_from_source
    AccountApplications::Updater.new(account_application: self).process
  end

  def set_idempotency_key
    unless idempotency_key
      self.idempotency_key =
        Base64.encode64("#{user_ids.join(',')}-#{product}-#{bank_client}-1")
    end
  end

  def all_kyc_data_present?
    person_applications.all? { |pa| pa.kyc_datum.present? }
  end

  def tp_response
    @tp_response ||= vault_client.apply_api.get(id: tp_id)
  end

  def tp_data
    @tp_data ||= tp_response&.data
  end
end
