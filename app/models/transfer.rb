# == Schema Information
#
# Table name: transfers
#
#  id                                     :bigint           not null, primary key
#  amount_in_cents                        :integer          not null
#  bypass_account_locked                  :boolean          default(FALSE)
#  bypass_ach_limit                       :boolean          default(FALSE), not null
#  cancelation_code                       :string
#  canceled_at                            :datetime
#  canceled_by_user                       :boolean          default(FALSE)
#  check_number                           :string
#  cleared_at                             :datetime
#  completion_estimate                    :date
#  context                                :string           default("transfer"), not null
#  counterparty_notified_at               :datetime
#  creator_type                           :string           not null
#  effective_date                         :date
#  error_message                          :string
#  fraud_risk_status                      :string
#  from_balance_in_cents_at_processing    :integer
#  from_type                              :string           not null
#  idempotency_key                        :string           not null
#  include_full_available_account_balance :boolean
#  is_account_funding_transfer            :boolean          default(FALSE), not null
#  is_bill_reserve_funding_transfer       :boolean          default(FALSE), not null
#  limit_type                             :string
#  memo                                   :string
#  notes                                  :text
#  process_now                            :boolean          default(FALSE), not null
#  process_on                             :date
#  processed_at                           :datetime
#  provider                               :string           not null
#  reminder_sent_at                       :datetime
#  require_balance_check                  :boolean          default(FALSE), not null
#  retry_on_cancel                        :boolean          default(FALSE), not null
#  scheduled_settlement                   :datetime
#  service                                :string           not null
#  source_ownership_overrider_type        :string
#  source_type                            :string
#  status                                 :string           default("hold"), not null
#  to_type                                :string           not null
#  tp_error                               :string
#  transaction_appeared_at                :datetime
#  wire_approval_reason                   :text
#  created_at                             :datetime         not null
#  updated_at                             :datetime         not null
#  account_id                             :integer
#  approved_by_id                         :integer
#  batch_tracker_id                       :integer
#  creator_id                             :integer          not null
#  from_id                                :integer          not null
#  original_transfer_id                   :integer
#  recurring_transfer_id                  :integer
#  root_adjustment_id                     :integer
#  source_id                              :integer
#  source_ownership_overrider_id          :integer
#  to_id                                  :integer          not null
#  tp_id                                  :string
#  zeta_payee_id                          :integer
#
# Indexes
#
#  index_transfers_on_account_id                   (account_id)
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_context                      (context)
#  index_transfers_on_counterparty_notified_at     (counterparty_notified_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_fraud_risk_status            (fraud_risk_status)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_idempotency_key              (idempotency_key) UNIQUE
#  index_transfers_on_limit_type                   (limit_type)
#  index_transfers_on_original_transfer_id         (original_transfer_id) UNIQUE
#  index_transfers_on_process_on                   (process_on)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_provider                     (provider)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_root_adjustment_id           (root_adjustment_id) UNIQUE
#  index_transfers_on_source_type_and_source_id    (source_type,source_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#  index_transfers_on_transaction_appeared_at      (transaction_appeared_at)
#

class Transfer < ApplicationRecord
  include PaymentDigestable
  include Transferrable
  include Migratable

  SUBMITTING_STATUS = 'submitting'
  PENDING_STATUS = 'pending'
  PROCESSING_STATUS = 'processing'
  CANCELED_STATUS = 'canceled'
  CLEARED_STATUS = 'cleared'
  ERRORED_STATUS = 'error'
  RETURNED_STATUS = 'returned'
  SENT_STATUS = 'sent'
  SUBMITTED_STATUSES = [
    PENDING_STATUS,
    CANCELED_STATUS,
    PROCESSING_STATUS,
    SENT_STATUS,
    RETURNED_STATUS,
    ERRORED_STATUS
  ]
  DEFAULT_CONTEXT = 'transfer'
  DEFAULT_SERVICE = 'standard'
  SAMEDAY_SERVICE = 'sameday'
  ON_DEMAND_SERVICE = 'on-demand'
  SERVICES = [DEFAULT_SERVICE, SAMEDAY_SERVICE]
  MEMO_LIMIT = 40
  NOTES_LIMIT = 400
  HIGH_RISK_ACH_LIMIT_IN_CENTS = 200_00

  DEFAULT_SEC_CODE = 'web'
  ACH_AND_WIRE_COMPLETED_STATUS = [
    CANCELED_STATUS,
    SENT_STATUS,
    RETURNED_STATUS,
    ERRORED_STATUS
  ]
  CHECK_COMPLETED_STATUSES = %w[
    canceled
    cleared
    paid
    dishonored
    error
    expired
    returned
    stop_payment
  ]
  COMPLETED_STATUSES = ACH_AND_WIRE_COMPLETED_STATUS | CHECK_COMPLETED_STATUSES
  FAILED_STATUSES = %w[canceled dishonored error expired returned stop_payment]

  # Cancelation Codes
  PLAID_AUTO_VERIF_FAILED_CODE = 'plaid_auto_verif_canceled'
  PLAID_MANUAL_VERIF_FAILED_CODE = 'plaid_manual_verif_canceled'
  PLAID_VERIFIED_BUT_CANCELED_CODE = 'plaid_verified_but_enroll_canceled'
  PLAID_VERIF_UNKNOWN_FAILED = 'plaid_unknown_canceled'
  NSF_FAILED_CODE = 'nsf_canceled'
  LIMIT_EXCEEDED_CODE = 'limit_exceeded'
  COUNTERPARTY_BLACKLISTED_CODE = 'counterparty_blacklisted'
  HIGH_RISK_RANGE_LIMIT_CODE = 'high_risk_too_frequent'
  ACCOUNT_CLOSED_CODE = 'account_closed'

  ASTRA_ACH_DEBIT_CODE = 'ach_debit'
  ASTRA_ACH_CREDIT_CODE = 'ach_credit'
  ASTRA_CARD_TO_CARD_DEPOSIT_CODE = 'card_to_card_deposit'
  ASTRA_DEPOSIT_MINIMUM = ENV.fetch('ASTRA_DEPOSIT_MINIMUM', 35_00).to_i
  ASTRA_WITHDRAWAL_MINIMUM = ENV.fetch('ASTRA_WITHDRAWAL_MINIMUM', 35_00).to_i

  attr_accessor :skip_notifications

  belongs_to :recurring_transfer, optional: true
  belongs_to :creator, optional: true, polymorphic: true
  belongs_to :source_ownership_overrider, optional: true, polymorphic: true
  belongs_to :source, polymorphic: true, optional: true
  belongs_to :batch_tracker, optional: true
  belongs_to :root_adjustment, optional: true, class_name: 'InternalAdjustment'
  belongs_to :wire_approved_by,
             optional: true,
             foreign_key: :approved_by_id,
             class_name: 'Admin'
  belongs_to :original_transfer, optional: true, class_name: 'Transfer'
  belongs_to :zeta_payee, optional: true, class_name: 'User'

  has_many :trans
  has_many :risk_datum, as: :source
  has_many :pending_disbursements, as: :source
  has_many :prediction_items, as: :source, dependent: :destroy
  has_many :fee_adjustments, class_name: 'InternalAdjustment', as: :source
  has_many :user_notes, as: :source, class_name: 'Note'

  has_one :astra_routine

  validates_presence_of :from_id,
                        :from_type,
                        :to_id,
                        :to_type,
                        :amount_in_cents,
                        :service,
                        :creator_id,
                        :creator_type

  validates :provider, inclusion: PROVIDERS + ['unknown']

  scope :unprocessed,
        lambda {
          where(processed_at: nil, tp_id: nil)
            .where.not(status: SUBMITTED_STATUSES)
        }
  scope :processed, -> { where.not(processed_at: nil) }
  scope :not_completed, -> { where.not(status: COMPLETED_STATUSES) }
  scope :not_canceled, -> { where.not(status: CANCELED_STATUS) }
  scope :not_errored, -> { where.not(status: ERRORED_STATUS) }
  scope :standard, -> { where(service: DEFAULT_SERVICE) }
  scope :sameday, -> { where(service: SAMEDAY_SERVICE) }
  scope :canceled, -> { where(status: CANCELED_STATUS) }
  scope :from_recurring, -> { where.not(recurring_transfer_id: nil) }
  scope :from_bill_payment, -> { where(source_type: BillPayment.name) }
  scope :paysomeone, -> { where(context: PaySomeone::Query::CONTEXT) }
  scope :zeta_pay, -> { where(context: PaySomeone::Query::ZETA_PAY_CONTEXT) }

  before_create :set_metadata
  before_save :disallow_bypass_ach_limit, unless: :internal_ach?
  before_save :remove_invalid_notes_characters
  before_commit :set_wire_service
  after_create :ensure_disbursements
  after_create :notify_creator_team_members
  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?
  after_save :update_bill_payment, if: :from_bill_payment?
  after_save :update_account_fields
  after_save :update_settlement, if: :saved_change_to_scheduled_settlement?
  after_save :update_bill_reserve_onboarding_status,
             if: :should_update_bill_reserve_onboarding_status?

  def self.external_for_account_on_hold(account:)
    Transfer
      .where(from_type: 'Counterparty', to: account)
      .or(Transfer.where(from_type: 'Counterparty', to: account.goals))
      .where(status: %w[pending sent])
      .where('completion_estimate > ?', Date.current)
  end

  def set_metadata
    estimate_completion
    set_is_account_funding_transfer
    set_retry_on_cancel
    set_idempotency_key
  end

  def set_is_account_funding_transfer
    self.is_account_funding_transfer =
      if from_type != 'Counterparty' || account.initially_funded_at?
        false
      else
        Transfer
          .where(account:, is_account_funding_transfer: true)
          .not_canceled
          .empty?
      end
  end

  def set_retry_on_cancel
    self.retry_on_cancel = true if is_account_funding_transfer
  end

  def set_wire_service
    self.service = ON_DEMAND_SERVICE if wire?
  end

  def set_idempotency_key
    self.idempotency_key = SecureRandom.hex unless idempotency_key.present?
  end

  def from_internal_adjustment?
    source&.is_a?(InternalAdjustment)
  end

  def from_bill_payment?
    source&.is_a?(BillPayment)
  end

  def from_automation_instance?
    source&.is_a?(AutomationInstance)
  end

  def registered_in_external_system?
    tp_id.present? || astra_routine.present?
  end

  def spawned_automation_instances
    return ::AutomationInstance.none unless recurring_transfer_id.present?

    ::AutomationInstance
      .joins(:automation)
      .where(
        automation: {
          source: recurring_transfer
        },
        process_on:
          (
            process_on.to_date -
              AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
          )..(
            process_on.to_date +
              AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
          )
      )
      .order(
        Arel.sql(
          ::AutomationInstance.sanitize_sql_array(
            # Order by the closest process_on date from either side of the transfer
            ['abs(? - automation_instances.process_on) ASC, id ASC', process_on]
          )
        )
      )
  end

  def failed?
    status.in?(FAILED_STATUSES)
  end

  def astra_deposit_fee_eligible?
    return false unless astra_deposit?
    return false if fee_adjustments.exists?

    !failed?
  end

  def astra_withdrawal_fee_eligible?
    return false unless astra_withdrawal?
    return false if fee_adjustments.exists?

    !failed?
  end

  def fee_eligible?
    # Do not assess fee if this transfer has already been disbursed,
    # fee has already been charged, or transfer is for a VIP account
    # or created by an admin for account closeout
    return false unless check? || wire?
    return false if creator_type == Admin.name
    return false if transaction_appeared_at?
    return false if fee_adjustments.exists?
    return true if wire?

    !account.is_vip?
  end

  def valid_provider?
    provider.in?(PROVIDERS)
  end

  def should_update_prediction_data?
    saved_change_to_amount_in_cents? || saved_change_to_completion_estimate? ||
      saved_change_to_status? || saved_change_to_transaction_appeared_at?
  end

  def can_process_now?
    return false unless process_on.present?

    process_on <= Date.current
  end

  def estimate_completion
    est = Transfers::CompletionEstimator.new(transfer: self).estimate
    self.completion_estimate = est if est
  end

  def update_completion_estimate
    orig_estimate = completion_estimate
    estimate_completion
    save
    if completion_estimate && completion_estimate != orig_estimate
      pending_disbursements.update_all(process_on: completion_estimate,
                                       updated_at: Time.current)
    end
    self
  end

  def update_settlement
    trans.where.not(scheduled_settlement_at: nil).update_all(
      updated_at: Time.current, scheduled_settlement_at: scheduled_settlement
    )
    update_bill_reserve_onboarding_status
  end

  def should_update_bill_reserve_onboarding_status?
    return false unless is_bill_reserve_funding_transfer?

    saved_change_to_status? || saved_change_to_transaction_appeared_at?
  end

  def update_bill_reserve_onboarding_status
    account.users.each do |user|
      user.update_bill_reserve_onboarding_status(account)
    end
  end

  # If money is leaving the account, its debit
  # if money is entering the account, its credit
  # zeta_book operates inversely
  def account_direction
    if internal_book?
      direction
    elsif internal_ach? || to_type == 'Counterparty'
      'debit'
    elsif odfi?
      'credit'
    end
  end

  def to_account
    @to_account ||=
      case to
      when Account
        to
      when Subaccount, BillReserve, Goal
        to.account
      end
  end

  def from_account
    @from_account ||=
      case from
      when Account
        from
      when Subaccount, BillReserve, Goal
        from.account
      end
  end

  def frequency
    recurring_transfer ? recurring_transfer.frequency : 'onetime'
  end

  def humanized_frequency
    if frequency == 'onetime'
      'one-time'
    else
      frequency.humanize(capitalize: false)
    end
  end

  def editable?
    return false if is_bill_reserve_funding_transfer?

    processed_at.blank? && tp_id.blank? && !failed?
  end

  def editable_by_user?(user)
    return false unless editable?
    return true if paysomeone?

    # If the transfer is to or from a counterparty,
    # the user must be the creator of the counterparty
    counterparties =
      [from, to].select { |involved| involved.is_a?(Counterparty) }
    if counterparties.count > 0 &&
       !counterparties.all? { |cp| cp.creator_id == user.id }
      return false
    end

    # If the transfer is from an account, the user must be the account owner
    return false if from.is_a?(Account) && from.user_ids.exclude?(user.id)

    true
  end

  def expected_hold_days
    return 0 unless provider == 'ach'

    2
  end

  def error_category
    return nil unless status.in?(%w[canceled error returned])
    return nil if status == 'canceled' && canceled_by_user

    if error_message.to_s.include?('counterparty')
      'counterparty'
    elsif /insuffici?ent funds/.match?(error_message.to_s) ||
          tp_error.to_s == 'non-sufficient funds'
      'funds'
    elsif error_message.to_s.include?('linked card')
      'astra_card'
    else
      'error'
    end
  end

  def returned_error_object
    return nil unless status == 'returned' || status == 'error'
    return nil unless tp_error.present?

    @returned_error_object ||=
      OpenStruct.new(Transfers::TransfersErrors::TRANSFERS_ERRORS[tp_error])
  end

  def upstream_data
    return @upstream_data if @upstream_data

    api =
      if ach? || internal_ach? || astra?
        :ach_api
      elsif external_book?
        :book_api
      elsif wire?
        :wire_api
      elsif check?
        :check_api
      end

    if astra_deposit?
      @upstream_data = astra_routine&.astra_transfer&.upstream_data
    elsif api
      @upstream_data = vault_client.send(api).get(id: tp_id)&.data
    end
  end

  def update_from_tp
    return false unless tp_id

    Transfers::Updater.new(transfer: self).process

    # update the current processable account now
    Accounts::Updater.new(account:, force_refresh: true).process

    # for books - have 2 delayed updates to give the data time to appear upstream
    return unless external_book?

    [from, to].map do |obj|
      next if obj.is_a?(InternalAccount)

      Accounts::UpdaterJob
        .set(wait_until: 30.seconds.from_now)
        .perform_later(
          account_id: obj.is_a?(Account) ? obj.id : obj.account.id
        )
    end
  end

  def enqueue
    Transfers::SubmittalJob.perform_later(transfer_id: id)
  end

  def vault_client
    return nil if internal_book?

    account.vault_client
  end

  def cancel!(by_user: true, error_message: nil, cancelation_code: nil)
    return false if status == CANCELED_STATUS

    Transfers::Canceler.new(
      transfer: self,
      by_user:,
      reason: error_message,
      cancelation_code:
    ).process

    if !by_user && source.is_a?(BillPayment)
      source.mark_errored(reason: error_message)
    end
    handle_funding_cancellation if for_account_fund?
    if !by_user && retry_on_cancel &&
       cancelation_code != Transfer::COUNTERPARTY_BLACKLISTED_CODE
      Transfers::CanceledRetrier.new(transfer: self).process
    end
  end

  def ensure_disbursements
    unless recurring_transfer && recurring_transfer.disbursements.present?
      return false
    end
    return false unless disbursements.none?

    recurring_transfer.disbursements.map do |disbursement|
      disbursements.create(
        effects: disbursement.effects,
        creator_id: disbursement.creator_id
      )
    end
  end

  def notify_creator_team_members
    return if skip_notifications
    return if from_internal_adjustment?
    return if internal_book?
    return unless persisted?

    account
      .users
      .map do |user|
        next if user.id == creator.id

        ActivityEvent.create(
          event: Activity::Transfers::Scheduled::EVENT,
          user:,
          meta: {
            id:,
            async: true
          }
        )
      end
      .compact
  end

  def eligible_for_predictive?
    return false if from_internal_adjustment?
    return false unless completion_estimate
    return false if internal_book? && process_now
    return false if service == ON_DEMAND_SERVICE

    true
  end

  def run_predictions
    return false unless eligible_for_predictive?

    amount_type =
      if internal_book?
        'credit'
      else
        odfi? ? 'credit' : 'debit'
      end

    PredictionItem.create(
      source: self,
      amount_in_cents:,
      amount_type:,
      code: 'transfer',
      status: 'active',
      confidence_score: 100,
      account:
    )
  end

  def update_prediction_data
    return false unless eligible_for_predictive?

    if prediction_items.empty? && completion_estimate
      run_predictions
    else
      prediction_items.update(amount_in_cents:)
      prediction_items.map do |pi|
        pi.possible_trans.update_all(prediction_update_params)
      end
    end
  end

  def prediction_update_params
    amount_type = odfi? ? 'credit' : 'debit'
    if transaction_appeared_at? || status.in?(%w[error returned])
      { expired_at: Time.current }
    elsif status == 'canceled'
      if cancelation_code.present? && !canceled_by_user &&
         provider == ACH_KEY && !retry_on_cancel
        {
          occurred_at: process_on,
          display_date: process_on,
          expire_on: process_on + 3.days,
          updated_at: Time.current
        }
      else
        { expired_at: Time.current,
          updated_at: Time.current }
      end
    else
      h = {
        amount_in_cents:
          amount_type == 'credit' ? amount_in_cents : -amount_in_cents,
        display_date: completion_estimate,
        occurred_at: completion_estimate,
        expire_on: completion_estimate,
        updated_at: Time.current
      }
      if saved_change_to_amount_in_cents?
        h[:name] =
          Namers::Transfer.new(source: self)
                          .predictive_name
      end
      h[:expired_at] = nil if completion_estimate > Date.today
      h
    end
  end

  def odfi?
    from_type == 'Counterparty'
  end

  def retryable_by_user?(user)
    return false unless eligible_for_retry?
    return false if from_internal_adjustment?
    return false if odfi? && creator_id.in?(user.me_and_partners.map(&:id))

    tp_id.nil?
  end

  def eligible_for_retry?
    return false unless status.in?(%w[error canceled])
    return false if account.closed?

    [from, to].all? do |involved|
      if involved.is_a?(Counterparty)
        involved.usable?
      elsif involved.is_a?(Account)
        !involved.closed?
      elsif involved.is_a?(Subaccount)
        involved.active?
      else
        true
      end
    end
  end

  def disallow_bypass_ach_limit
    assign_attributes(bypass_ach_limit: false)
  end

  def for_account_fund?
    return false unless ach_pull?
    return false if account.initially_funded_at?

    other_funding_xfer_exists =
      Transfer
      .where(
        account:,
        from_type: 'Counterparty',
        provider: Transfer::ACH_KEY
      )
      .not_completed
      .not_canceled
      .not_errored
      .where.not(id:)
      .exists?

    return false if other_funding_xfer_exists

    amount_in_cents > Tran::MICRODEPOSIT_THRESHOLD
  end

  def paysomeone?
    context == 'paysomeone'
  end

  def zeta_pay?
    context == PaySomeone::Query::ZETA_PAY_CONTEXT && provider == BOOK_KEY &&
      zeta_pay_recipient_account&.zeta_pay_eligible?
  end

  def zeta_pay_recipient_account
    return nil unless context == PaySomeone::Query::ZETA_PAY_CONTEXT

    if to.is_a?(Account)
      to
    elsif to.is_a?(Subaccount)
      to.account
    end
  end

  def owner
    return nil if recurring_transfer_id
    return nil unless creator.is_a?(User)

    creator
  end

  def owner_avatar_url(size: 120)
    owner&.profile&.avatar&.url(width: size, height: size)
  end

  def involves_subaccount?
    from.is_a?(Subaccount) || to.is_a?(Subaccount)
  end

  def astra_transfer_type
    if from_type == Counterparty.name
      ASTRA_CARD_TO_CARD_DEPOSIT_CODE
    elsif to_type == Counterparty.name
      ASTRA_ACH_CREDIT_CODE
    end
  end

  def astra_addenda
    # must be unique per routine
    case astra_transfer_type
    # not currently used:
    # when 'ach_debit'
    #   "ACH Debit #{idempotency_key || id}"
    when ASTRA_ACH_CREDIT_CODE
      "ACH Credit #{idempotency_key || id}"
    when ASTRA_CARD_TO_CARD_DEPOSIT_CODE
      "Card to Card Deposit #{idempotency_key || id}"
    end
  end

  private

  def update_bill_payment
    if from_bill_payment? &&
       (notes != source.memo || amount_in_cents != source.amount_in_cents)
      source.update(memo: notes, amount_in_cents:)
    end
  end

  def update_account_fields
    account.update(has_had_transfer: true) unless account.has_had_transfer?
  end

  def handle_funding_cancellation
    return if skip_notifications

    reload
    return false unless canceled_by_user? && status == CANCELED_STATUS

    ActivityEvent.create(
      event: Activity::Accounts::FundingTransferCanceled::EVENT,
      user: creator,
      meta: {
        id: account_id
      }
    )
  end

  def remove_invalid_notes_characters
    return if notes.blank?

    notes&.remove_smart_quotes!

    # Incoming & internal transfers are unaffected
    return unless paysomeone?

    # ACH transfers don't need to have chars stripped
    return if ach?

    notes&.convert_to_ascii!
  end
end
