# == Schema Information
#
# Table name: traces
#
#  id                       :bigint           not null, primary key
#  atm_network_fee_in_cents :integer
#  atm_transaction          :boolean          default(FALSE), not null
#  card_present             :boolean          default(FALSE), not null
#  clearance_processed_at   :datetime
#  credit_processed_at      :datetime
#  decline                  :boolean          default(FALSE), not null
#  ecommerce                :boolean          default(FALSE)
#  eligible_fee_type        :string
#  fee_applies              :boolean          default(FALSE), not null
#  fee_processed_at         :datetime
#  force_skip_fees          :boolean          default(FALSE), not null
#  foreign_transaction      :boolean          default(FALSE), not null
#  fraud_risk_score         :integer
#  network                  :string
#  out_of_network_atm       :boolean          default(FALSE), not null
#  pin_present              :boolean          default(FALSE)
#  source_type              :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :bigint
#  source_id                :bigint
#  trace_id                 :string           not null
#
# Indexes
#
#  index_traces_on_account_id           (account_id)
#  index_traces_on_atm_transaction      (atm_transaction)
#  index_traces_on_card_present         (card_present)
#  index_traces_on_decline              (decline)
#  index_traces_on_fee_applies          (fee_applies)
#  index_traces_on_fee_processed_at     (fee_processed_at)
#  index_traces_on_foreign_transaction  (foreign_transaction)
#  index_traces_on_out_of_network_atm   (out_of_network_atm)
#  index_traces_on_source               (source_type,source_id)
#  index_traces_on_trace_id             (trace_id) UNIQUE
#
class Trace < ApplicationRecord
  MINS_TILL_FEE_CAPTURE = 10

  # Could be a card, check deposit, etc.
  belongs_to :source, polymorphic: true, optional: true

  has_many :card_events, foreign_key: :trace_id, primary_key: :trace_id
  has_many :raw_card_events, through: :card_events
  has_one :tran, foreign_key: :external_trace_id, primary_key: :trace_id
  has_many :tran_events, foreign_key: :trace_id, primary_key: :trace_id
  belongs_to :account, optional: true

  validates :trace_id, presence: true, uniqueness: true

  after_save :update_from_sources, if: :should_update_from_sources?
  after_save :assess_fee, if: :should_assess_fee?
  after_save :refund_atm_fee, if: :should_refund_atm_fee?

  delegate :amount_in_cents, to: :tran, allow_nil: true

  def merchant_location
    ecommerce? ? 'Online' : card_events.map(&:merchant_location).compact.first
  end

  def should_update_from_sources?
    saved_change_to_atm_transaction? || saved_change_to_card_present? ||
      saved_change_to_foreign_transaction? ||
      saved_change_to_clearance_processed_at? ||
      saved_change_to_force_skip_fees?
  end

  def should_refund_atm_fee?
    !credit_processed_at? && atm_refund_eligible?
  end

  def atm_refund_eligible?
    !decline && tran.present? && atm_transaction? && atm_network_fee_in_cents&.positive? && fee_exempt?
  end

  def should_assess_fee?
    return false if force_skip_fees || fee_already_charged?

    chargeable? && !atm_refund_eligible?
  end

  def chargeable?
    !force_skip_fees &&
      !skip_fees? &&
      !decline &&
      tran.present? &&
      account.present? && # need the account to charge the fee
      calculate_eligible_fee_type.present? &&
      calculate_eligible_fee_type != Fee::NONE_KEY &&
      !fee_exempt?
  end

  def refund_atm_fee
    RedisMutex.with_lock("Trace.refund_atm_fee.#{trace_id}") do
      return unless should_refund_atm_fee?

      creator = ::InternalAdjustments::CreditCreator.new(
        source: self,
        amount_in_cents: [
          2_50,
          atm_network_fee_in_cents
        ].min,
        to_account: account
      )
      credit = creator.process
      credit&.process(delay_until: MINS_TILL_FEE_CAPTURE.minutes.from_now)
      update!(credit_processed_at: Time.current)
    end
  rescue RedisMutex::LockError
    # Another process is already charging the fee, so do nothing.
  end

  def fee_exempt?
    return true if force_skip_fees

    unless atm_transaction? && tran.present? && account.present? && account&.is_vip?
      return false
    end

    # Check to see if any other ATM txes exist this month
    # (not including this one) that have not been charged a fee.
    # If so, don't exempt this fee.
    !other_fee_exempt_traces.exists?
  end

  def other_fee_exempt_traces(date: Time.current)
    ::Trace.where.not(
      trace_id:
    ).where(
      account:,
      atm_transaction: true,
      force_skip_fees: true,
      created_at: date.beginning_of_month..date
    )
  end

  def chargeable_astra_deposit_transaction?
    return false if skip_fees? || tran&.transfer_id.blank?

    tran.amount_in_cents.positive? &&
      tran.transfer.astra_deposit_fee_eligible?
  end

  # We'll charge a fee for a foreign transaction (where a card was
  # present) once the transaction has cleared (not on auths).
  def chargeable_foreign_transaction?
    return false if skip_fees?

    foreign_transaction? && card_present? && clearance_exists?
  end

  def chargeable_atm_transaction?
    return false if skip_fees?

    !decline && atm_transaction?
  end

  def chargeable_foreign_atm_transaction?
    return false if skip_fees?

    !decline && foreign_transaction? && atm_transaction?
  end

  def skip_fees?
    @skip_fees ||= card_events.where(skip_fees: true).exists?
  end

  def fee_already_charged?
    fee_processed_at? || ::InternalAdjustment.exists?(source: fee_source)
  end

  def calculate_eligible_fee_type
    return Fee::NONE_KEY if decline? || skip_fees?

    if chargeable_foreign_atm_transaction?
      Fee::FOREIGN_OUT_OF_NETWORK_ATM_KEY
    elsif chargeable_atm_transaction?
      Fee::OUT_OF_NETWORK_ATM_KEY
    elsif chargeable_foreign_transaction?
      Fee::FOREIGN_TRANSACTION_KEY
    elsif chargeable_astra_deposit_transaction?
      Fee::ASTRA_ACH_CREDIT_FEE_KEY
    else
      Fee::NONE_KEY
    end
  end

  # Each source (CardEvent, TranEvent, or Tran) touches the trace
  # after_save, so this code will run when any Traceable record is saved.
  def update_from_sources
    assign_attributes(
      account: tran&.account || card_events.first&.card&.account,
      atm_transaction: atm_transaction? || card_events.atm.exists?,
      card_present: card_present? || raw_card_events.any?(&:card_present?),
      decline: decline? || card_events.declined.exists?,
      ecommerce: ecommerce? || raw_card_events.any?(&:ecommerce?),
      foreign_transaction:
        foreign_transaction? || raw_card_events.any?(&:foreign_merchant?),
      clearance_processed_at:
        clearance_processed_at || tran&.clearance_processed_at,
      out_of_network_atm: card_events.out_of_network_atm.exists?,
      atm_network_fee_in_cents: atm_network_fee_in_cents.presence ||
        card_events.pluck(:atm_network_fee_in_cents).compact.max.presence,
      pin_present: pin_present? || card_events.pin_present.exists?,
      network: card_events.map(&:network).compact.first,
      fraud_risk_score:
        fraud_risk_score ||
          raw_card_events.map(&:fraud_risk_score).compact.max.presence,
      eligible_fee_type: calculate_eligible_fee_type
    )
    # #chargeable? & fee_exempt? methods rely on the above
    # attributes being set already
    assign_attributes(
      fee_applies: chargeable?,
      force_skip_fees: force_skip_fees || skip_fees? || fee_exempt?
    )
    save!
  end

  def fee_source
    @fee_source ||=
      if chargeable_astra_deposit_transaction?
        tran.transfer
      else
        card_events.capture.first || card_events.approved.first
      end
  end

  def assess_fee
    RedisMutex.with_lock("Trace.charge_fee.#{trace_id}") do
      return if fee_exempt? || fee_processed_at?

      if fee_source.nil?
        ErrorLog.create(
          message:
            "No #{chargeable_astra_deposit_transaction? ? 'astra transfer' : 'capture event'} found for trace; unable to assess fee",
          source: self,
          location: "#{self.class.name}#assess_fee",
          data: {
            trace_id:,
            clearance_processed_at:,
            eligible_fee_type:
          }
        )
        return
      end

      fee = InternalAdjustments::ChargeCreator.new(source: fee_source).process
      if fee
        fee&.process(delay_until: MINS_TILL_FEE_CAPTURE.minutes.from_now)
        update!(fee_processed_at: Time.current)
      end
    rescue RedisMutex::LockError
      # Another process is already charging the fee, so do nothing.
    end
  end

  def clearance_exists?
    return true if clearance_processed_at?

    tran&.clearance_processed_at? ||
      tran_events
        .where.not(
          external_type: [TranEvent::HOLD_KEY, TranEvent::RELEASE_KEY]
        )
        .exists?
  end
end
