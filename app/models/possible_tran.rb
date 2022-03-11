# == Schema Information
#
# Table name: possible_trans
#
#  id                 :bigint           not null, primary key
#  amount_in_cents    :integer          not null
#  description        :string
#  display_date       :date             not null
#  expired_at         :datetime
#  name               :string           not null
#  occurred_at        :date             not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :integer          not null
#  bill_payment_id    :integer
#  category_id        :integer
#  check_deposit_id   :integer
#  goal_id            :integer
#  prediction_item_id :integer          not null
#  transfer_id        :integer
#
# Indexes
#
#  index_possible_trans_on_account_id          (account_id)
#  index_possible_trans_on_bill_payment_id     (bill_payment_id)
#  index_possible_trans_on_category_id         (category_id)
#  index_possible_trans_on_check_deposit_id    (check_deposit_id)
#  index_possible_trans_on_display_date        (display_date)
#  index_possible_trans_on_expired_at          (expired_at)
#  index_possible_trans_on_goal_id             (goal_id)
#  index_possible_trans_on_occurred_at         (occurred_at)
#  index_possible_trans_on_prediction_item_id  (prediction_item_id)
#  index_possible_trans_on_transfer_id         (transfer_id)
#
class PossibleTran < ApplicationRecord
  belongs_to :account
  belongs_to :bill_payment, optional: true
  belongs_to :check_deposit, optional: true
  belongs_to :goal, optional: true
  belongs_to :prediction_item
  belongs_to :transfer, optional: true
  belongs_to :category, optional: true

  before_create :set_display_date
  before_create :ensure_category
  before_save :ensure_category

  after_commit :instrument_upsert

  scope :not_expired, -> { where(expired_at: nil) }

  def self.expired_predictions
    where(expired_at: nil).where('occurred_at <= ?', Date.current)
  end

  def instrument_upsert
    account.user_ids.map do |user_id|
      Notifications::Event.instrument(
        Notifications::Event::POSSIBLE_TRAN_MODIFIED,
        id: id,
        user_id: user_id,
        account_id: account.id
      )
    end
  end

  def set_display_date
    self.display_date = occurred_at
  end

  def primary_user
    account.users.first
  end

  def credit?
    !debit?
  end

  def debit?
    amount_in_cents < 0
  end

  def ensure_category
    return if category_id
    default_category =
      primary_user&.categories&.find_by(name: Tran::DEFAULT_CATEGORY)
    self.category_id = default_category&.id
  end

  ##### MAINTAIN PARITY WITH Types::TransactionType #####

  def transaction_type
    'unknown'
  end

  def support_conversation
    nil
  end

  def merchant_location
    nil
  end

  def charged_at
    nil
  end

  def posted_at
    nil
  end

  def card
    nil
  end

  def user_accessible_transfer
    transfer&.source_type == InternalAdjustment.name ? nil : transfer
  end

  def interest
    false
  end

  def category_name
    category&.name
  end

  def code
    'purchase'
  end

  def notes
    Note.none
  end

  def originated_bills
    Bill.none
  end

  def owner_id
    nil
  end

  def ownership
    'shared'
  end

  def pending
    true
  end

  def transfer_completion_estimate
    display_date
  end

  def check_deposit_completion_estimate
    display_date
  end

  def comments
    Comment.none
  end

  def original_category
    category&.name
  end

  def original_name
    name
  end

  def interest
    false
  end

  def source_type
    if transfer_id
      'Transfer'
    elsif check_deposit_id
      'CheckDeposit'
    elsif bill_payment_id
      prediction_item.source&.bill_id ? 'BillPayment' : 'Checkbook'
    elsif goal_id
      'Goal'
    else
      prediction_item.code == 'paycheck' ? 'DirectDeposit' : 'Transaction'
    end
  end

  def source_id
    transfer_id || check_deposit_id || bill_payment_id || goal_id ||
      prediction_item.source_id
  end
end
