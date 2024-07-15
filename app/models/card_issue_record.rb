# == Schema Information
#
# Table name: card_issue_records
#
#  id                        :bigint           not null, primary key
#  disable_processing_set_at :datetime
#  fee_code                  :string
#  fee_override_reason       :string
#  idempotency_key           :string
#  notifications_sent_at     :datetime
#  processed_at              :datetime
#  skip_notifications        :boolean          default(FALSE)
#  template                  :string           default("standard"), not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :integer
#  card_id                   :integer
#  card_product_id           :integer
#  companion_id              :integer
#  replaces_card_id          :integer
#  user_id                   :integer
#
# Indexes
#
#  index_card_issue_records_on_account_id_and_user_id  (account_id,user_id)
#  index_card_issue_records_on_card_id                 (card_id)
#  index_card_issue_records_on_idempotency_key         (idempotency_key) UNIQUE
#
class CardIssueRecord < ApplicationRecord
  belongs_to :account
  belongs_to :user
  belongs_to :card_product, optional: true
  belongs_to :card, optional: true
  belongs_to :companion, optional: true

  validates :idempotency_key, presence: true, uniqueness: true

  def enqueue_issuing
    ::Cards::IssueCardJob.perform_later(id: id)
  end

  def notifications_sent?
    notifications_sent_at.present?
  end

  def disable_processing?
    disable_processing_set_at.present?
  end

  def chargeable?
    Cards::FeeCodeDeriver.chargeable?(fee_code)
  end
end
