# == Schema Information
#
# Table name: possible_trans
#
#  id                 :bigint           not null, primary key
#  amount_in_cents    :integer          not null
#  description        :string
#  display_date       :date             not null
#  expire_on          :date
#  expired_at         :datetime
#  idempotency_key    :string
#  name               :string           not null
#  occurred_at        :date             not null
#  zeta_ownership     :boolean          default(FALSE)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :integer          not null
#  bill_payment_id    :integer
#  category_id        :integer
#  check_deposit_id   :integer
#  owner_id           :integer
#  prediction_item_id :integer          not null
#  subaccount_id      :integer
#  transfer_id        :integer
#
# Indexes
#
#  index_possible_trans_on_account_id                (account_id)
#  index_possible_trans_on_bill_payment_id           (bill_payment_id)
#  index_possible_trans_on_category_id               (category_id)
#  index_possible_trans_on_check_deposit_id          (check_deposit_id)
#  index_possible_trans_on_display_date              (display_date)
#  index_possible_trans_on_expire_on_and_expired_at  (expire_on,expired_at)
#  index_possible_trans_on_expired_at                (expired_at)
#  index_possible_trans_on_idempotency_key           (idempotency_key) UNIQUE
#  index_possible_trans_on_occurred_at               (occurred_at)
#  index_possible_trans_on_prediction_item_id        (prediction_item_id)
#  index_possible_trans_on_subaccount_id             (subaccount_id)
#  index_possible_trans_on_transfer_id               (transfer_id)
#
class PossibleTran < ApplicationRecord
  alias_attribute :goal_id, :subaccount_id

  belongs_to :account
  belongs_to :bill_payment, optional: true
  belongs_to :check_deposit, optional: true
  belongs_to :goal,
             -> { where(type: 'Goal') },
             optional: true,
             foreign_key: :subaccount_id
  belongs_to :subaccount, optional: true

  belongs_to :prediction_item
  belongs_to :transfer, optional: true
  belongs_to :category, optional: true
  belongs_to :owner, class_name: 'User', optional: true

  before_save :ensure_display_date
  before_save :ensure_idempotency_key
  before_create :ensure_category
  before_save :ensure_category

  after_commit :instrument_upsert

  scope :not_expired, -> { where(expired_at: nil) }

  def instrument_upsert
    Sockets::Deliverer.new(
      obj: self,
      event: Sockets::Deliverer::EVENTS[:possible_tran_update]
    ).process
  end

  def owner_type
    User.name
  end

  def ensure_display_date
    self.display_date = occurred_at
  end

  def ensure_idempotency_key
    return unless idempotency_key.blank?

    to = prediction_item.source.try(:to)
    self.idempotency_key =
      if to.present?
        [
          prediction_item_id,
          occurred_at.to_date.to_fs(:db),
          account_id,
          to.class.name,
          to.id
        ].join('.')
      else
        [prediction_item_id, occurred_at.to_date.to_fs(:db), account_id].join(
          '.'
        )
      end
  end

  def associated_to_tran_stream?
    prediction_item.source.is_a?(PaycheckStream)
  end

  def primary_user
    account.users.first
  end

  def ensure_category
    return if category_id
    return unless primary_user.present?

    self.category_id = account&.team&.default_category&.id
  end

  ##### MAINTAIN PARITY WITH Types::TransactionType #####
  def user_accessible_transfer
    transfer
  end

  def credit?
    amount_in_cents > 0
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

  def merchant_hold_expires_at
    nil
  end

  def recurring_transfer_frequency
    if transfer
      transfer&.recurring_transfer&.frequency
    elsif prediction_item.code == 'paycheck'
      prediction_item.source.frequency
    elsif prediction_item.source.is_a?(AutomationInstance)
      prediction_item.source.automation&.frequency
    elsif prediction_item.source.is_a?(PaycheckStream)
      prediction_item.source.frequency
    end
  end

  def notes
    Note.none
  end

  def originated_bills
    Bill.none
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

  def source_type
    if transfer_id
      'Transfer'
    elsif check_deposit_id
      'CheckDeposit'
    elsif bill_payment_id
      'BillPayment'
    elsif goal.present?
      'Goal'
    elsif subaccount.present?
      subaccount.type
    elsif prediction_item.source.is_a?(AutomationInstance)
      'AutomationInstance'
    elsif prediction_item.source.is_a?(PaycheckStream)
      'PaycheckStream'
    else
      prediction_item.code == 'paycheck' ? 'DirectDeposit' : 'Transaction'
    end
  end

  def source_id
    transfer_id || check_deposit_id || bill_payment_id || goal_id ||
      subaccount_id || prediction_item.source_id
  end

  def owner_avatar_url(size: 120)
    owner ? owner.profile&.avatar&.url(width: size, height: size) : nil
  end

  def is_zeta_ownership?
    zeta_ownership
  end

  def envelope_amount_in_cents
    subaccount_id ? amount_in_cents : 0
  end
end
