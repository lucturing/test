# == Schema Information
#
# Table name: internal_adjustments
#
#  id                      :bigint           not null, primary key
#  amount_in_cents         :integer          not null
#  canceled_at             :datetime
#  code                    :string           not null
#  creator_type            :string           not null
#  error_message           :string
#  from_type               :string           not null
#  idempotency_key         :string           not null
#  processing_completed_at :datetime
#  processing_initiated_at :datetime
#  reason                  :text
#  source_type             :string
#  status                  :string
#  to_type                 :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  creator_id              :integer          not null
#  from_id                 :integer          not null
#  source_id               :integer
#  to_id                   :integer          not null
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
  INTEREST_TX_NAME = 'Zeta Savings Boost'

  LIST =
    %w[
      wire_fee
      wire_return
      atm_return
      other
      account_close_charge_off
      interest_disbursement
      referral_conversion_referrer
      referral_conversion_referred
    ].map(&:freeze)

  belongs_to :creator, polymorphic: true
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true
  belongs_to :source, polymorphic: true, optional: true

  has_many :transfers, as: :root_adjustment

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

  scope :processable, -> { where(processing_initiated_at: nil) }

  def process
    return false if in_processing? || completed_processing?
    InternalAdjustments::Processor.new(ia: self).process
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

  def derived_transaction_name(for_account: nil)
    if code == 'interest_disbursement'
      INTEREST_TX_NAME
    elsif code.in? %w[referral_conversion_referrer referral_conversion_referred]
      referral_name(account: for_account)
    elsif code == 'wire_fee'
      'Zeta Wire Fee'
    elsif code == 'wire_return'
      'Zeta Wire Fee Return'
    elsif to_type == 'Account'
      'Zeta Deposit'
    else
      'Zeta Fee'
    end
  end

  private

  def referral_name(account:)
    log = source
    return 'Referral bonus' if log.blank?

    if log.referred_account == account
      referrer_name = log.referral_link.owner.first_name
      referrer_name ? "Referral bonus from #{referrer_name}" : 'Referral bonus'
    else
      referred_name = log.referred_name
      referred_name ? "Referral bonus: #{referred_name}" : 'Referral bonus'
    end
  end
end
