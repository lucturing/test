# == Schema Information
#
# Table name: card_events
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  atm_network              :string
#  atm_network_fee_in_cents :integer
#  clean_name               :string
#  currency                 :string
#  decline_reason           :string
#  eligible_fee_type        :string           default("none"), not null
#  enriched_at              :datetime
#  external_created_at      :datetime
#  external_updated_at      :datetime
#  foreign_transaction      :boolean          default(FALSE), not null
#  message_type             :string           not null
#  network                  :string
#  network_created_at       :datetime
#  owner_notified_at        :datetime
#  pan_entry_mode           :string
#  pin_present              :boolean
#  processor                :string
#  skip_fees                :boolean          default(FALSE), not null
#  status                   :string           not null
#  token_requestor_name     :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_id                  :bigint           not null
#  external_bank_id         :string
#  external_card_id         :string           not null
#  external_id              :string           not null
#  external_org_id          :string
#  merchant_id              :integer
#  token_reference_id       :string
#  token_requestor_id       :string
#  trace_id                 :string
#  tran_event_id            :bigint
#  tran_id                  :bigint
#
# Indexes
#
#  index_card_events_on_card_id             (card_id)
#  index_card_events_on_eligible_fee_type   (eligible_fee_type)
#  index_card_events_on_external_id         (external_id) UNIQUE
#  index_card_events_on_merchant_id         (merchant_id)
#  index_card_events_on_token_reference_id  (token_reference_id)
#  index_card_events_on_trace_id            (trace_id)
#  index_card_events_on_tran_event_id       (tran_event_id)
#  index_card_events_on_tran_id             (tran_id)
#
class CardEvent < ApplicationRecord
  include Traceable
  traceable_on :atm_network,
               :atm_network_fee_in_cents,
               :message_type,
               :status,
               :trace_id,
               :decline_reason,
               :foreign_transaction

  MINS_TILL_FEE_CAPTURE = 10

  # Message types: https://developers.treasuryprime.com/docs/card-event#message-types
  ACCOUNT_VERIFICATION = 'account-verification-request'
  AUTH_CAPTURE = 'auth-capture'
  AUTH_CLEAR = 'auth-clear-request'
  AUTH_CLEAR_REVERSAL = 'auth-clear-reversal'
  AUTH_REQUEST = 'auth-request'
  AUTH_REVERSAL = 'auth-reversal'
  BALANCE_INQUIRY = 'balance-inquiry-request'
  FORCE_CAPTURE = 'force-capture' # undocumented; refers to a withdrawal
  INCREMENTAL_AUTH = 'incremental-auth-request'
  REFUND_AUTH = 'refund-auth-request'
  REFUND_AUTH_REVERSAL = 'refund-auth-reversal'
  TOKEN_ACTIVATION_REQUEST = 'token-activation-request'
  TOKEN_ADVICE = 'token-advice'

  STATUS_CODES = {
    denied: 'denied',
    approved: 'approved',
    received: 'received',
    timeout: 'timeout',
    pending: 'pending'
  }

  NOTIFIABLE_DECLINE_REASONS = {
    'invalid cvv' => :invalid_cvv,
    'incorrect pin' => :incorrect_pin,
    'avs decline' => :avs_decline,
    'card expiration mismatch' => :card_expiration_mismatch,
    'denied by card controls: usage limit reached' => :usage_limit_reached,
    'denied by card controls: blocked merchant' => :blocked_merchant,
    'card suspended' => :card_suspended,
    'nsf' => :nsf,
    'card not active' => :card_not_active
  }

  # Events we don't expect to see a corresponding tran for
  NON_TRANSACTION_EVENTS = [
    ACCOUNT_VERIFICATION,
    BALANCE_INQUIRY,
    TOKEN_ACTIVATION_REQUEST,
    TOKEN_ADVICE
  ]

  belongs_to :tran, optional: true

  belongs_to :tran_event, optional: true
  belongs_to :merchant, optional: true
  belongs_to :card, optional: true
  has_one :user, through: :card
  has_many :internal_adjustments, as: :source
  has_one :raw_card_event

  alias_attribute :original_name, :clean_name

  scope :atm, -> { where.not(atm_network_fee_in_cents: nil) }
  scope :out_of_network_atm, -> { where('atm_network_fee_in_cents > 0') }
  scope :in_network_atm, -> { where(atm_network_fee_in_cents: 0) }
  scope :declined, -> { where.not(decline_reason: nil) }
  scope :approved, -> { where(status: STATUS_CODES[:approved]) }
  scope :capture,
        -> { approved.where(message_type: [AUTH_CAPTURE, AUTH_CLEAR]) }

  before_create :set_fee_type
  after_create :assess_fee
  after_create :recalculate_user_engagement_profile, if: :decline?

  delegate :account, to: :card

  STATUS_CODES.map do |code, key|
    define_method "#{code}?" do
      status == key
    end
  end

  def decline?
    decline_reason.present?
  end

  def set_fee_type
    self.eligible_fee_type =
      if is_foreign_out_of_network_atm?
        Fee::NONE_KEY # handled by the Trace
      elsif is_out_of_network_atm?
        Fee::OUT_OF_NETWORK_ATM_KEY
      else
        Fee::NONE_KEY
      end
  end

  def merchant_location
    return unless merchant.present? && trace.present?

    if trace.card_present?
      "#{merchant.city&.split(' ')&.map(&:capitalize)&.join(' ')}, #{merchant.state} #{merchant.postal_code} #{merchant.country}"
    else
      'Online'
    end
  end

  def notifiable?
    return false unless decline_reason.present?
    NOTIFIABLE_DECLINE_REASONS
      .keys
      .select { |k| decline_reason.downcase.include?(k) }
      .present?
  end

  def decline_category
    return nil if decline_reason.blank?
    key =
      NOTIFIABLE_DECLINE_REASONS
        .keys
        .select { |k| decline_reason.downcase.include?(k) }
        .first
    key ? NOTIFIABLE_DECLINE_REASONS[key] : :other
  end

  def is_foreign_out_of_network_atm?
    is_out_of_network_atm? && foreign_transaction?
  end

  def is_out_of_network_atm?
    atm_network_fee_in_cents.present? && atm_network_fee_in_cents > 0
  end

  # Dont put this in CardEvents::Processor - it runs multiple times
  def assess_fee
    return if eligible_fee_type == Fee::NONE_KEY || skip_fees || decline?
    fee = InternalAdjustments::ChargeCreator.new(source: self).process
    fee&.process(delay_until: MINS_TILL_FEE_CAPTURE.minutes.from_now)
  end

  private

  def recalculate_user_engagement_profile
    if card&.user.present?
      Engagement::UserProfileUpdaterJob.perform_later(user_id: card.user_id)
    end
  end
end
