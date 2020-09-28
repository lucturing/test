# == Schema Information
#
# Table name: trans
#
#  id                         :bigint           not null, primary key
#  account_balance_in_cents   :bigint
#  amount_in_cents            :bigint           not null
#  check_number               :string
#  code                       :string           default("other")
#  description                :string
#  fingerprint                :string
#  name                       :string           not null
#  occurred_at                :datetime
#  pending                    :boolean          default(FALSE)
#  processed_data_at          :datetime
#  processed_notifications_at :datetime
#  tp_type                    :string           default("purchase"), not null
#  wire                       :string
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :integer          not null
#  goal_id                    :integer
#  tp_ach_id                  :string
#  tp_check_id                :string
#  tp_id                      :string
#  tp_wire_id                 :string
#  transfer_id                :integer
#
# Indexes
#
#  index_trans_on_account_id                  (account_id)
#  index_trans_on_code                        (code)
#  index_trans_on_goal_id                     (goal_id)
#  index_trans_on_occurred_at                 (occurred_at)
#  index_trans_on_pending                     (pending)
#  index_trans_on_processed_data_at           (processed_data_at)
#  index_trans_on_processed_notifications_at  (processed_notifications_at)
#  index_trans_on_tp_id                       (tp_id) UNIQUE
#  index_trans_on_tp_type                     (tp_type)
#

class Tran < ApplicationRecord
  belongs_to :account
  belongs_to :transfer, optional: true
  belongs_to :goal, optional: true
  has_one :conversation, as: :source
  has_many :comments, through: :conversation

  validates_presence_of :account_id, :amount_in_cents, :name

  scope :pending, -> { where(pending: true) }
  scope :posted, -> { where(pending: false) }

  scope :credit, -> { where('amount_in_cents > ?', 0) }
  scope :debit, -> { where('amount_in_cents < ?', 0) }

  scope :not_hold, -> { where.not(tp_type: 'hold') }

  after_create :handle_create

  def credit?
    !debit?
  end

  def debit?
    amount_in_cents < 0
  end

  def can_be_commented_on_by?(user)
    account.user_ids.include?(user.id)
  end

  def convo_title
    name
  end

  def handle_create; end
end
