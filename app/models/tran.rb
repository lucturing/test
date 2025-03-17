# == Schema Information
#
# Table name: trans
#
#  id                             :bigint           not null, primary key
#  account_balance_in_cents       :bigint
#  amount_in_cents                :bigint           not null
#  archived_at                    :datetime
#  archived_reason                :string
#  bank_timestamp                 :datetime
#  chargeback_type                :string
#  check_number                   :string
#  clearance_processed_at         :datetime
#  code                           :string           default("other")
#  description                    :string
#  direct_deposit                 :boolean          default(FALSE), not null
#  display_date                   :date
#  envelope_amount_in_cents       :integer          default(0), not null
#  extended_timestamp             :string
#  fee                            :boolean          default(FALSE), not null
#  fingerprint                    :string
#  has_notes                      :boolean          default(FALSE), not null
#  hold_released_at               :datetime
#  interest                       :boolean          default(FALSE), not null
#  merchant_hold_expires_at       :datetime
#  merchant_location              :string
#  name                           :string           not null
#  name_is_stable                 :boolean          default(FALSE)
#  network_recurring_flagged      :boolean          default(FALSE), not null
#  occurred_at                    :datetime
#  original_category              :string           default("other expense"), not null
#  original_description           :string
#  original_name                  :string
#  owner_type                     :string
#  pending                        :boolean          default(FALSE)
#  processed_data_at              :datetime
#  processed_name                 :string
#  processed_notifications_at     :datetime
#  recurring_transfer_frequency   :string
#  refund                         :boolean          default(FALSE), not null
#  related_transfer_ids           :text             default([]), not null, is an Array
#  release_hold_on                :date
#  scheduled_settlement_at        :datetime
#  status_timeline                :jsonb            not null
#  tp_type                        :string           default("purchase"), not null
#  type_source                    :string
#  wire                           :string
#  zeta_ownership                 :boolean          default(FALSE), not null
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  account_id                     :integer          not null
#  bill_payment_id                :integer
#  bureau_vendor_id               :integer
#  card_event_id                  :integer
#  card_id                        :bigint
#  category_editor_id             :integer
#  category_id                    :integer
#  check_deposit_id               :integer
#  external_trace_id              :string
#  incoming_ach_datum_id          :integer
#  name_editor_id                 :integer
#  owner_id                       :bigint
#  parent_id                      :integer
#  recurring_item_stream_id       :integer
#  related_automation_instance_id :integer
#  spend_from_editor_id           :integer
#  subaccount_id                  :integer
#  tp_ach_id                      :string
#  tp_billpay_payment_id          :string
#  tp_book_id                     :string
#  tp_card_id                     :string
#  tp_check_id                    :string
#  tp_id                          :string
#  tp_issued_check_id             :string
#  tp_wire_id                     :string
#  transfer_id                    :integer
#  vendor_matcher_id              :integer
#
# Indexes
#
#  index_trans_on_account_id                   (account_id)
#  index_trans_on_archived_at                  (archived_at)
#  index_trans_on_bank_timestamp               (bank_timestamp)
#  index_trans_on_bill_payment_id              (bill_payment_id)
#  index_trans_on_card_id                      (card_id)
#  index_trans_on_category_id                  (category_id)
#  index_trans_on_check_deposit_id             (check_deposit_id)
#  index_trans_on_code                         (code)
#  index_trans_on_direct_deposit               (direct_deposit)
#  index_trans_on_display_date                 (display_date)
#  index_trans_on_display_date_and_created_at  (display_date,created_at)
#  index_trans_on_external_trace_id            (external_trace_id) UNIQUE
#  index_trans_on_has_notes                    (has_notes)
#  index_trans_on_incoming_ach_datum_id        (incoming_ach_datum_id)
#  index_trans_on_interest                     (interest)
#  index_trans_on_occurred_at                  (occurred_at)
#  index_trans_on_owner_id_and_owner_type      (owner_id,owner_type)
#  index_trans_on_parent_id                    (parent_id)
#  index_trans_on_pending                      (pending)
#  index_trans_on_processed_data_at            (processed_data_at)
#  index_trans_on_processed_notifications_at   (processed_notifications_at)
#  index_trans_on_recurring_item_stream_id     (recurring_item_stream_id)
#  index_trans_on_release_hold_on              (release_hold_on)
#  index_trans_on_scheduled_settlement_at      (scheduled_settlement_at)
#  index_trans_on_subaccount_id                (subaccount_id)
#  index_trans_on_tp_book_id                   (tp_book_id)
#  index_trans_on_tp_id                        (tp_id) UNIQUE
#  index_trans_on_tp_type                      (tp_type)
#  index_trans_on_transfer_id                  (transfer_id)
#  index_trans_on_type_source                  (type_source)
#  index_trans_on_vendor_matcher_id            (vendor_matcher_id)
#

class Tran < ApplicationRecord
  include Traceable
  trace_id_field :external_trace_id
  traceable_on :external_trace_id, :amount_in_cents, :clearance_processed_at

  MICRODEPOSIT_THRESHOLD = 100
  DEFAULT_CATEGORY = 'other expense'
  DEPOSIT_HEURISTIC = '%zeta ext%'
  FBO_DEPOSIT_HEURISTIC = /^ACH IN \[\d+\]\[WEB\]$/
  BILLPAY_TYPE = 'bill_payment'
  TRANSFER_TYPE = 'transfer'
  CHECK_DEPOSIT_TYPE = 'check_deposit'
  CARD_TYPE = 'card'
  INTEREST_TYPE = 'interest'
  FEE_TYPE = 'fee'
  PAYDAY_TYPE = 'payday'
  INCOMING_ACH_DATUM_TYPE = 'incoming_ach_datum'
  VIA_METHODS = %w[ach card wire check mobile_check_deposit zeta_pay].freeze

  attr_accessor :editor

  alias_attribute :trace_id, :external_trace_id
  alias_attribute :goal_id, :subaccount_id

  attribute :rollup, :boolean, default: false

  belongs_to :account
  has_one :team, through: :account
  belongs_to :transfer, optional: true
  belongs_to :goal,
             -> { where(type: 'Goal') },
             optional: true,
             foreign_key: :subaccount_id
  belongs_to :subaccount, optional: true
  has_many :ledger_items, as: :source
  belongs_to :check_deposit, optional: true
  belongs_to :bill_payment, optional: true
  has_one :bill, through: :bill_payment
  belongs_to :spend_from_editor, optional: true, class_name: 'User'
  belongs_to :parent, optional: true, class_name: 'Tran'
  belongs_to :recurring_item_stream, optional: true
  belongs_to :incoming_ach_datum, optional: true
  has_one :paycheck_stream, through: :incoming_ach_datum

  has_many :card_events
  has_many :cx_complaint_trans
  has_many :cx_complaints, through: :cx_complaint_trans

  belongs_to :card, optional: true
  belongs_to :owner, optional: true, polymorphic: true

  has_many :children, class_name: 'Tran', foreign_key: :parent_id

  has_one :conversation, as: :source
  has_one :referred_referral_log,
          foreign_key: :referred_payout_transaction_id,
          class_name: '::ReferralLog'
  has_one :referrer_referral_log,
          foreign_key: :referrer_payout_transaction_id,
          class_name: '::ReferralLog'
  belongs_to :related_automation_instance,
             class_name: 'AutomationInstance',
             foreign_key: :related_automation_instance_id,
             optional: true
  has_many :originated_bills, as: :source, class_name: 'Bill'
  has_many :comments, through: :conversation
  belongs_to :category, optional: true
  has_many :notes, as: :source
  has_many :predicted_items, class_name: 'PredictionItem', as: :source
  has_many :generated_rules, class_name: 'Rule', as: :source
  has_many :tran_events
  has_many :transaction_rules
  has_many :risk_datum, as: :source
  has_many :rules, through: :transaction_rules
  has_many :applied_rules,
           -> { active },
           through: :transaction_rules,
           source: :rule
  has_many :memories,
           -> { where(deleted_at: nil) },
           class_name: 'Asset',
           as: :parent

  validates_presence_of :account_id, :amount_in_cents, :name

  scope :pending, -> { where(pending: true) }
  scope :posted, -> { where(pending: false) }

  scope :credit, -> { where('trans.amount_in_cents > ?', 0) }
  scope :debit, -> { where('trans.amount_in_cents < ?', 0) }

  scope :not_hold, -> { where.not(tp_type: 'hold') }
  scope :hold,
        -> { where(tp_type: 'hold').where.not('name ilike ?', '%ck lo%') }
  scope :real, -> { where.not(tp_id: nil) }
  scope :direct_deposit, -> { where(direct_deposit: true) }
  scope :from_card,
        -> { where('type_source = ?', 'card').or(where.not(card_id: nil)) }
  scope :unprocessed, -> { where(processed_notifications_at: nil) }
  scope :data_processed, -> { where.not(processed_data_at: nil) }
  scope :not_microdeposit,
        -> { where('amount_in_cents > ?', MICRODEPOSIT_THRESHOLD) }
  scope :from_wire,
        lambda {
          joins(:transfer).where(
            transfer: {
              provider: Transferrable::WIRE_KEY
            }
          )
        }
  scope :for_withdrawal_transfers,
        lambda {
          debit.joins(:transfer).where(transfer: { to_type: 'Counterparty' })
        }
  scope :for_deposit_transfers,
        lambda {
          credit.joins(:transfer).where(transfer: { from_type: 'Counterparty' })
        }
  scope :for_incoming_zeta_pay_transfers,
        lambda {
          credit
            .joins(:transfer)
            .where(transfer: { context: PaySomeone::Query::ZETA_PAY_CONTEXT })
            .where.not(transfer: { zeta_payee_id: nil })
        }

  scope :not_archived, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }
  scope :not_children, -> { where(parent_id: nil) }
  scope :subaccount_disbursements, -> { where(code: 'subaccount_disbursement') }

  before_create :set_display_date
  before_save :ensure_refund_flag
  before_create :ensure_category_and_name
  before_save :ensure_category_and_name
  before_save :update_status_timeline
  after_save :update_tp_data, if: :saved_change_to_tp_needed_fields?
  after_create :update_tp_data
  after_save :update_recurring_item_stream,
             if: :saved_change_to_recurring_item_stream_id?

  def associated_to_tran_stream?
    paycheck_stream&.eligible_for_automation?
  end

  def support_conversation
    # TODO: https://askzeta.atlassian.net/browse/ENG-57
    nil
  end

  def saved_change_to_tp_needed_fields?
    saved_change_to_interest || saved_change_to_fee
  end

  def set_display_date
    return if display_date

    self.display_date =
      occurred_at.to_date > Date.current ? Date.current : occurred_at.to_date
  end

  def hold_type
    return unless scheduled_settlement_at.present? && hold_released_at.nil?

    'bank_hold'
  end

  def hold_release_date
    scheduled_settlement_at || transfer_completion_estimate
  end

  def subject_to_bank_hold?
    @subject_to_bank_hold ||= transfer&.ach_pull? && hold_release_date.present?
  end

  def category_name
    category&.name
  end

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

  def transfer_completion_estimate
    return nil unless transfer_id

    transfer&.scheduled_settlement || transfer&.completion_estimate
  end

  def check_deposit_completion_estimate
    return nil unless check_deposit_id

    check_deposit&.completion_estimate&.to_date
  end

  def ensure_category_and_name
    self.category_id = account.team&.default_category&.id unless category_id
    self.processed_name = name unless processed_name
  end

  def ensure_refund_flag
    return if refund?

    self.refund = true if is_refund?
  end

  def is_refund?
    return false if is_push_to_card?

    # must be a card transaction for an amount greater than 0
    return false unless amount_in_cents.positive? && card_id.present?

    # not all positive card transactions are refunds
    return false unless description&.match?(/refund/i)

    # eliminate Square Cash and Zelle
    return false if description&.match?(/SQC\*|ZEL\*/)

    true
  end

  def is_push_to_card?
    # must be a card transaction for an amount greater than 0
    return false unless amount_in_cents.positive? && card_id.present?

    card_events.exists?(message_type: 'original-credit-auth-clear-request')
  end

  def eligible_for_enrichment
    tp_id.present? && transfer_id.nil? && check_deposit_id.nil? &&
      tp_wire_id.nil? && category_editor_id.nil? && chargeback_type.nil?
  end

  def source_type
    if bill_payment_id
      'BillPayment'
    elsif transfer_id
      'Transfer'
    elsif check_deposit_id
      'CheckDeposit'
    elsif subaccount.present?
      subaccount.type
    end
  end

  def internal_adjustment?
    transfer&.source_type === InternalAdjustment.name
  end

  def transaction_type
    if interest?
      INTEREST_TYPE
    elsif internal_adjustment? && amount_in_cents < 0
      FEE_TYPE
    elsif internal_adjustment? && amount_in_cents >= 0
      'unknown'
    elsif transfer&.from_bill_payment?
      BILLPAY_TYPE
    elsif transfer&.from_automation_instance?
      PAYDAY_TYPE
    elsif transfer_id
      TRANSFER_TYPE
    elsif check_deposit_id
      CHECK_DEPOSIT_TYPE
    elsif incoming_ach_datum_id
      INCOMING_ACH_DATUM_TYPE
    elsif card_id && external_trace_id
      CARD_TYPE
    else
      'unknown'
    end
  end

  def user_accessible_transfer
    return nil if internal_adjustment?

    transfer
  end

  def source_id
    transfer_id || check_deposit_id || bill_payment_id || goal_id || nil
  end

  def remove_rule(rule)
    transaction_rules.find_by(rule_id: rule.id).update(deleted_at: Time.current)
  end

  def archived?
    archived_at.present?
  end

  def owner_avatar_url(size: 120)
    return nil unless owner

    if owner_type == Companion.name
      owner.avatar&.url(width: size, height: size)
    else
      owner.profile&.avatar&.url(width: size, height: size)
    end
  end

  def is_zeta_interest?
    interest
  end

  def is_zeta_ownership?
    interest || zeta_ownership || transfer&.from_automation_instance? ||
      transfer&.source&.is_a?(BillPayment) || false
  end

  def update_status_timeline
    self.status_timeline =
      Transactions::StatusTimeline::Deriver.new(tran: self).timeline
  end

  def tp_data
    return nil unless tp_id

    account.vault_client.transaction_api.get(id: tp_id)
  end

  def machine_name_editable?
    false if name_editor_id || vendor_matcher_id || name_is_stable?
  end

  def update_tp_data
    Transactions::TpUpdaterJob.perform_later(id:) if interest || fee
  end

  def card_events_flagged_recurring?
    card_events
      .map(&:raw_card_event)
      .compact
      .map { |ce| ce.raw_response.dig('networkdata', 'pos', 'is_recurring') }
      .include?(true) || false
  end

  def update_recurring_item_stream
    return unless recurring_item_stream.present?

    recurring_item_stream.run_predictions
  end

  def is_automated
    related_automation_instance_id.present?
  end
end
