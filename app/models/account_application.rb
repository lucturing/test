# == Schema Information
#
# Table name: account_applications
#
#  id                   :bigint           not null, primary key
#  archived_at          :datetime
#  demo                 :boolean          default(FALSE), not null
#  idempotency_key      :string           not null
#  kyc_status           :jsonb            not null
#  product              :string           not null
#  response             :string
#  response_status_code :string
#  response_timestamp   :datetime
#  status               :string           default("pending"), not null
#  user_ids             :text             is an Array
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer
#  archiver_id          :integer
#  tp_id                :string
#
# Indexes
#
#  index_account_applications_on_account_id       (account_id)
#  index_account_applications_on_archived_at      (archived_at)
#  index_account_applications_on_demo             (demo)
#  index_account_applications_on_idempotency_key  (idempotency_key) UNIQUE
#  index_account_applications_on_product          (product)
#  index_account_applications_on_status           (status)
#  index_account_applications_on_user_ids         (user_ids) USING gin
#

class AccountApplication < ApplicationRecord
  PRODUCT = 'personal_checking'

  has_one :account
  belongs_to :archiver, class_name: 'Admin', optional: true
  delegate :profile, to: :user

  scope :not_demo, -> { where(demo: false) }
  scope :not_archived, -> { where(archived_at: nil) }

  before_create :set_idempotency_key

  def archive(by:)
    return false if archived_at
    return false if account.present?
    update(
      archived_at: Time.now.utc,
      archiver: by,
      idempotency_key: idempotency_key + "-archived-#{Time.now.utc.to_i}"
    )
  end

  def users
    User.where(id: user_ids)
  end

  def tp_client
    Treasury::Apply.new(account_application: self)
  end

  def update_from_tp
    AccountApplications::Updater.new(account_application: self).process
  end

  def set_idempotency_key
    unless idempotency_key
      self.idempotency_key =
        Base64.encode64("#{user_ids.join(',')}-#{product}-1")
    end
  end

  def decline_reason
    kyc_status.dig("#{users.first.tp_id}", 'reason')
  end
end
