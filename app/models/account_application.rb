# == Schema Information
#
# Table name: account_applications
#
#  id                                :bigint           not null, primary key
#  account_type                      :string           default("joint"), not null
#  application_type                  :string           default("standard"), not null
#  archived_at                       :datetime
#  automatically_issue_cards         :boolean          default(FALSE), not null
#  bank_client                       :string           default("miser"), not null
#  cx_notified_at                    :datetime
#  demo                              :boolean          default(FALSE), not null
#  deprecated_person_application_ids :text             default([]), not null, is an Array
#  deprecated_user_ids               :text             is an Array
#  final_decisioned_at               :datetime
#  idempotency_key                   :string           not null
#  kyc_model                         :string           default("tp_alloy"), not null
#  manual_review_mailers_sent_at     :datetime
#  new_team_name                     :string
#  original_status                   :string
#  product                           :string           not null
#  send_manual_review_reminders_on   :date
#  skip_notifications                :boolean          default(FALSE)
#  status                            :string           default("pending"), not null
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#  account_id                        :integer
#  archiver_id                       :integer
#  new_household_id                  :integer
#  team_id                           :integer
#  tp_id                             :string
#
# Indexes
#
#  index_account_applications_on_account_id                         (account_id)
#  index_account_applications_on_archived_at                        (archived_at)
#  index_account_applications_on_demo                               (demo)
#  index_account_applications_on_deprecated_person_application_ids  (deprecated_person_application_ids) USING gin
#  index_account_applications_on_deprecated_user_ids                (deprecated_user_ids) USING gin
#  index_account_applications_on_idempotency_key                    (idempotency_key) UNIQUE
#  index_account_applications_on_original_status                    (original_status)
#  index_account_applications_on_product                            (product)
#  index_account_applications_on_send_manual_review_reminders_on    (send_manual_review_reminders_on)
#  index_account_applications_on_status                             (status)
#

class AccountApplication < ApplicationRecord
  STANDARD_KEY = 'standard'.freeze
  ADDITIONAL_KEY = 'additional'.freeze
  COMPANION_KEY = 'companion'.freeze

  COMPLETED_STATUSES = [
    Treasury::Utils::APPROVED_STATUS,
    Treasury::Utils::REJECTED_STATUS
  ]

  PRODUCT = 'personal_checking'

  enum account_type: {
    individual: Account::INDIVIDUAL_TYPE,
    joint: Account::JOINT_TYPE
  }

  has_one :account
  belongs_to :result_account,
             class_name: Account.name,
             optional: true,
             foreign_key: :account_id
  has_many :invitations

  belongs_to :archiver, class_name: 'Admin', optional: true
  belongs_to :team, optional: true

  has_many :account_person_applications
  has_many :person_applications, through: :account_person_applications

  has_many :users, through: :person_applications, source_type: 'User'

  scope :not_demo, -> { where(demo: false) }
  scope :not_archived, -> { where(archived_at: nil) }

  scope :individual, -> { where(account_type: Account::INDIVIDUAL_TYPE) }
  scope :joint, -> { where(account_type: Account::JOINT_TYPE) }
  scope :fbo, -> { where(bank_client: Vault::Client::TP_FBO_KEY) }
  scope :miser, -> { where(bank_client: Vault::Client::TP_MISER_KEY) }
  scope :standard, -> { where(application_type: STANDARD_KEY) }
  scope :additional, -> { where(application_type: ADDITIONAL_KEY) }
  scope :companion, -> { where(application_type: COMPANION_KEY) }
  scope :inflight, lambda {
                     where.not(status: [Treasury::Utils::APPROVED_STATUS,
                                        Treasury::Utils::REJECTED_STATUS,
                                        Treasury::Utils::MANUAL_REVIEW])
                   }

  scope :manual_review, -> { where(status: Treasury::Utils::MANUAL_REVIEW) }

  after_commit :update_user_trackers
  after_save :instrument_update, if: :saved_change_to_status?

  validates_presence_of :idempotency_key, :kyc_model

  def standard?
    application_type == STANDARD_KEY
  end

  def additional?
    application_type == ADDITIONAL_KEY
  end

  def companion?
    application_type == COMPANION_KEY
  end

  def archived?
    archived_at.present?
  end

  def instrument_update
    result_account&.instrument_update
  end

  def update_user_trackers
    segments = []
    return unless saved_change_to_account_id? || saved_change_to_status?

    users.map do |u|
      Users::HiveSubscribeJob
        .set(wait_until: 1.minute.from_now)
        .perform_later(id: u.id, segments: ['all'])
    end
  end

  def archive(by:)
    return false if archived_at
    return false if account.present?

    update(
      archived_at: Time.current,
      archiver: by,
      idempotency_key: idempotency_key + "-archived-#{Time.current.to_i}"
    )
  end

  def documentation_requests
    @documentation_requests ||=
      DocumentationRequest.where(source: person_applications)
  end

  def vault_client
    @vault_client ||= Vault::Client.new(context: bank_client)
  end

  def update_from_source
    updater.process
  end

  def updater
    @updater ||=
      AccountApplications::Updaters::Tp::Default.new(account_application: self)
  end

  def all_kyc_data_present?
    person_applications.all? { |pa| pa.kyc_datum.present? }
  end

  def tp_response
    @tp_response ||=
      if additional? || companion?
        vault_client.apply_additional_api.get(id: tp_id)
      else
        vault_client.apply_api.get(id: tp_id)
      end
  end

  def tp_data
    @tp_data ||= tp_response&.data
  end

  def in_progress?
    return false if status.in?(COMPLETED_STATUSES)

    if kyc_model == Alloy::Utils::TP_MODEL
      # tp_alloy model has a tp id while KYC is being run
      tp_id.present?
    else
      # zeta models have no TP id until KYC passes
      !tp_id.present?
    end
  end

  def approved?
    status == Treasury::Utils::APPROVED_STATUS
  end

  def manual_review?
    status == Treasury::Utils::MANUAL_REVIEW
  end

  def rejected?
    status == Treasury::Utils::REJECTED_STATUS
  end

  def joint?
    account_type == Account::JOINT_TYPE
  end

  def submitter
    @submitter ||= AccountApplications::Processor.new(account_application: self)
  end

  def submit
    submitter.process(async: false)
  end
end
