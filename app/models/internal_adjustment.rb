# == Schema Information
#
# Table name: internal_adjustments
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  canceled_at              :datetime
#  code                     :string           not null
#  creator_type             :string           not null
#  error_message            :string
#  from_type                :string           not null
#  idempotency_key          :string           not null
#  processing_completed_at  :datetime
#  processing_initiated_at  :datetime
#  realized_amount_in_cents :integer          default(0), not null
#  reason                   :text
#  source_type              :string
#  status                   :string
#  subcode                  :string
#  to_type                  :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  source_id                :integer
#  to_id                    :integer          not null
#
# Indexes
#
#  index_internal_adjustments_on_code                         (code)
#  index_internal_adjustments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_internal_adjustments_on_from_type_and_from_id        (from_type,from_id)
#  index_internal_adjustments_on_idempotency_key              (idempotency_key) UNIQUE
#  index_internal_adjustments_on_source_type_and_source_id    (source_type,source_id)
#  index_internal_adjustments_on_status                       (status)
#  index_internal_adjustments_on_to_type_and_to_id            (to_type,to_id)
#
class InternalAdjustment < ApplicationRecord
  CHARGE_OFF_CODE = 'account_close_charge_off'
  INTEREST_DISBURSEMENT_CODE = 'interest_disbursement'

  LIST =
    (
      %w[
        other
        referral_conversion_referrer
        referral_conversion_referred
        marketing_promo
      ] + [
        CHARGE_OFF_CODE,
        INTEREST_DISBURSEMENT_CODE,
        Fee::ASTRA_ACH_CREDIT_FEE_KEY,
        Fee::ASTRA_ACH_CREDIT_FEE_RETURN_KEY,
        Fee::ATM_FEE_CREDIT_CODE,
        Fee::WIRE_KEY,
        Fee::WIRE_RETURN_KEY,
        Fee::OUT_OF_NETWORK_ATM_KEY,
        Fee::OUT_OF_NETWORK_ATM_RETURN_KEY,
        Fee::PREMIUM_TAXES_FEE,
        Fee::FOREIGN_TRANSACTION_KEY,
        Fee::FOREIGN_TRANSACTION_RETURN_KEY,
        Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY,
        Fee::FOREIGN_OUT_OF_NETWORK_ATM_RETURN_KEY,
        Fee::SUBSCRIPTION_INVOICE_FEE_KEY,
        Fee::SUBSCRIPTION_INVOICE_FEE_RETURN_KEY,
        Fee::CARD_REPLACEMENT_KEY,
        Fee::CARD_REPLACEMENT_RETURN_KEY,
        Fee::CHECK_ISSUE_KEY,
        Fee::CHECK_ISSUE_RETURN_KEY
      ]
    ).map(&:freeze)

  NOT_FEE_CODES = %w[
    other
    account_close_charge_off
    referral_conversion_referrer
    referral_conversion_referred
    marketing_promo
  ] + [
    INTEREST_DISBURSEMENT_CODE
  ]

  VIP_SUBCODE = 'vip'
  STD_SUBCODE = 'std'

  belongs_to :creator, polymorphic: true
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true
  belongs_to :source, polymorphic: true, optional: true

  has_many :transfers, foreign_key: :root_adjustment_id

  validates_presence_of :amount_in_cents,
                        :code,
                        :creator_type,
                        :creator_id,
                        :idempotency_key,
                        :from_type,
                        :from_id,
                        :to_type,
                        :to_id

  validates :amount_in_cents, numericality: { greater_than_or_equal_to: 0 }
  validates :code, inclusion: LIST
  validates :idempotency_key, uniqueness: true

  scope :processable, -> { where(processing_initiated_at: nil) }
  before_save :ensure_reason

  def ensure_reason
    assign_attributes(reason: code) unless reason.present?
  end

  def process(delay_until: nil)
    return false if in_processing? || completed_processing?

    if delay_until
      InternalAdjustments::ProcessorJob
        .set(wait_until: delay_until)
        .perform_later(id:)
    else
      processor.process
    end
  end

  def fee?
    code && !code.in?(NOT_FEE_CODES)
  end

  def processor
    @processor ||= InternalAdjustments::Processor.new(ia: self)
  end

  def cancel(reason:)
    return false if in_processing? || completed_processing?
    return true if canceled?

    update(canceled_at: Time.current, status: 'canceled', error_message: reason)
  end

  def canceled?
    canceled_at.present?
  end

  def in_processing?
    processing_initiated_at.present? && !completed_processing?
  end

  def completed_processing?
    processing_completed_at.present?
  end

  def derived_transaction_name
    Namers::Transfers::InternalAdjustment.new(
      transfer: Transfer.new(root_adjustment: self)
    ).name
  end

  def reversal_code
    if code === Fee::WIRE_KEY
      Fee::WIRE_RETURN_KEY
    elsif code === Fee::OUT_OF_NETWORK_ATM_KEY
      Fee::OUT_OF_NETWORK_ATM_RETURN_KEY
    elsif code === Fee::SUBSCRIPTION_INVOICE_FEE_KEY
      Fee::SUBSCRIPTION_INVOICE_FEE_RETURN_KEY
    elsif code === Fee::FOREIGN_TRANSACTION_KEY
      Fee::FOREIGN_TRANSACTION_RETURN_KEY
    elsif code === Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY
      Fee::FOREIGN_OUT_OF_NETWORK_ATM_RETURN_KEY
    elsif code === Fee::CARD_REPLACEMENT_KEY
      Fee::CARD_REPLACEMENT_RETURN_KEY
    elsif code === Fee::CHECK_ISSUE_KEY
      Fee::CHECK_ISSUE_RETURN_KEY
    elsif code === Fee::ASTRA_ACH_CREDIT_FEE_KEY
      Fee::ASTRA_ACH_CREDIT_FEE_RETURN_KEY
    else
      'other'
    end
  end

  def reversal_idempotency_key
    "refund-internal-adjustment-#{id}"
  end
end
