# == Schema Information
#
# Table name: bill_payments
#
#  id                                :bigint           not null, primary key
#  amount_in_cents                   :integer          not null
#  bill_idempotency_key              :string
#  canceled_at                       :datetime
#  canceler_type                     :string
#  context                           :string           default("billpay"), not null
#  counterparty_notified_at          :datetime
#  deprecated_deliver_by_date        :date
#  deprecated_from_type              :string
#  deprecated_original_send_date     :date
#  deprecated_remediation_expired_at :datetime
#  deprecated_send_date              :date
#  deprecated_tp_error               :string
#  deprecated_tp_status              :string
#  deprecated_will_deliver           :boolean          default(TRUE)
#  due_date                          :date             not null
#  error_message                     :string
#  memo                              :string
#  original_due_date                 :datetime
#  payable                           :boolean          default(FALSE)
#  processed_at                      :datetime
#  source_synced_at                  :datetime
#  status                            :string           default("pending")
#  transaction_appeared_at           :date
#  user_edited_amount                :boolean          default(FALSE)
#  user_edited_due_date              :boolean          default(FALSE), not null
#  user_edited_status                :boolean          default(FALSE)
#  user_skipped_at                   :datetime
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#  account_id                        :integer          not null
#  bill_id                           :integer
#  canceler_id                       :integer
#  deprecated_bill_counterparty_id   :integer
#  deprecated_creator_id             :integer
#  deprecated_from_id                :integer
#  deprecated_tp_id                  :string
#  skipped_by_id                     :bigint
#
# Indexes
#
#  index_bill_payments_on_account_id                (account_id)
#  index_bill_payments_on_bill_id                   (bill_id)
#  index_bill_payments_on_bill_idempotency_key      (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_bills_with_info_fields    (canceled_at,status,transaction_appeared_at,due_date)
#  index_bill_payments_on_canceled_at               (canceled_at)
#  index_bill_payments_on_context                   (context)
#  index_bill_payments_on_counterparty_notified_at  (counterparty_notified_at)
#  index_bill_payments_on_due_date                  (due_date)
#  index_bill_payments_on_original_due_date         (original_due_date)
#  index_bill_payments_on_payable                   (payable)
#  index_bill_payments_on_skipped_by_id             (skipped_by_id)
#  index_bill_payments_on_status                    (status)
#  index_bill_payments_on_transaction_appeared_at   (transaction_appeared_at)
#

class BillPayment < ApplicationRecord
  include ApplicationHelper

  # Number of days a bill can remain past-due before we expire it.
  EXPIRATION_GRACE_PERIOD = 30

  PENDING_STATUS = 'pending'
  PROCESSED_STATUS = 'processed'
  COMPLETED_STATUS = 'completed'
  ERROR_STATUS = 'error'
  CANCELED_STATUS = 'canceled'
  SKIPPED_STATUS = 'skipped'
  EXPIRED_STATUS = 'expired'

  COMPLETED_STATUSES = [
    COMPLETED_STATUS,
    ERROR_STATUS,
    CANCELED_STATUS,
    EXPIRED_STATUS
  ]

  UNTAGGABLE_STATUSES = [
    ERROR_STATUS,
    CANCELED_STATUS,
    EXPIRED_STATUS,
    SKIPPED_STATUS
  ]

  delegate :frequency, to: :bill, allow_nil: true

  belongs_to :account
  belongs_to :bill, optional: true
  belongs_to :bill_counterparty, optional: true
  belongs_to :canceler, polymorphic: true, optional: true
  belongs_to :skipped_by, class_name: 'User', optional: true

  has_many :trans
  has_many :prediction_items, as: :source, dependent: :destroy

  has_one :transfer, as: :source
  has_one :creator, through: :bill
  has_one :bill_reserve, through: :bill

  validates_presence_of :amount_in_cents, :account_id
  validates_uniqueness_of :bill_idempotency_key, allow_nil: true

  scope :not_canceled, -> { where(canceled_at: nil) }
  scope :canceled_by_user,
        -> { where.not(canceled_at: nil).where.not(canceler_id: nil) }
  scope :not_skipped, -> { where(user_skipped_at: nil) }
  scope :unpaid, -> { where(transaction_appeared_at: nil) }
  scope :paid,
        lambda {
          where(status: COMPLETED_STATUS).or(
            where.not(transaction_appeared_at: nil)
          )
        }
  scope :with_processed_transfer,
        -> { joins(:transfer).where.not(transfer: { tp_id: nil }) }
  scope :without_processed_transfer,
        -> { left_joins(:transfer).where(transfer: { tp_id: nil }) }

  scope :paid_but_not_past_due,
        lambda { |timezone: nil|
          paid.where(
            'due_date >= ?',
            Time
              .current
              .in_time_zone(timezone || User::DEFAULT_TIMEZONE)
              .to_date
          )
        }
  scope :eligible_for_transaction_association,
        lambda { |include_paid: false, timezone: nil|
          if include_paid
            paid_but_not_past_due(timezone: timezone || User::DEFAULT_TIMEZONE)
              .or(unpaid)
              .where.not(
                status: [
                  SKIPPED_STATUS,
                  ERROR_STATUS,
                  CANCELED_STATUS,
                  EXPIRED_STATUS
                ]
              )
              .where(context: 'billpay')
          else
            not_canceled.unpaid.incomplete.where(context: 'billpay')
          end
        }
  scope :payable, -> { where(payable: true) }
  scope :tracked, -> { where(payable: false) }
  scope :incomplete,
        lambda {
          where(
            status: [PENDING_STATUS, PROCESSED_STATUS]
          )
        }
  scope :all_complete_statuses,
        lambda {
          not_canceled.where.not(status: [PENDING_STATUS, PROCESSED_STATUS])
        }
  scope :manual_reserve,
        -> { joins(:bill).where(bills: { reserve_mode: 'manual' }) }
  scope :smart_reserve,
        -> { joins(:bill).where(bills: { reserve_mode: 'smart' }) }

  # All Bill payments, regardless of paid/unpaid/errored/canceled
  #  status in the parent account's bill reserve window.
  scope :in_reserve_window,
        lambda { |timezone: nil|
          joins(:account).where(
            <<~SQL,
              due_date BETWEEN#{' '}
               ?::DATE - '? days'::INTERVAL#{' '}
                AND (
                  ?::DATE#{' '}
                  + (accounts.bill_reserve_window_days - 1 || ' days')::INTERVAL
                )
            SQL
            Time
              .current
              .in_time_zone(timezone || User::DEFAULT_TIMEZONE)
              .to_date,
            EXPIRATION_GRACE_PERIOD,
            Time
              .current
              .in_time_zone(timezone || User::DEFAULT_TIMEZONE)
              .to_date
          )
        }

  # Intended to show the user which payment for their
  # bill will come due next in the future
  scope :outstanding, -> { not_canceled.not_skipped.unpaid.incomplete }

  # TODO: Remove once we're ordering paginated bills by `position`
  # This scope retrieves only the earliest due bill payment per bill.
  scope :earliest,
        lambda { |scope: nil|
          # Preparing for an inner self join
          bps = BillPayment.arel_table
          earliest = BillPayment.arel_table.alias('earliest')

          # Order by due date after determining status order
          incomplete =
            bps[:status].eq_any(
              [PENDING_STATUS, PROCESSED_STATUS, ERROR_STATUS]
            )
          complete = bps[:status].eq_any([SKIPPED_STATUS, COMPLETED_STATUS])
          comp_case_stmt =
            Arel::Nodes::Case.new.when(complete).then(bps[:due_date]).else(nil)
          inc_case_stmt =
            Arel::Nodes::Case
            .new
            .when(incomplete)
            .then(bps[:due_date])
            .else(nil)

          # use passed-in scope to narrow things down if provided
          source = scope&.arel || bps.project(bps[:id])

          # provided scope, ordered earliest due date first, distinct on bill ID
          subquery =
            source
            .distinct_on(bps[:bill_id])
            .order(
              bps[:bill_id],
              inc_case_stmt.asc,
              comp_case_stmt.desc.nulls_last
            )

          # self join bill payments to our scoped subquery (earliest due by bill ID)
          join =
            bps.create_join(
              subquery.as(earliest.name),
              bps.create_on(bps[:id].eq(earliest[:id]))
            )
          joins(join)
        }

  # Bill payments that can be used to calculate a user's
  #  total $ target to satisfy all unpaid payments in
  #  their bill reserve window
  scope :for_reserve_target,
        lambda { |timezone: nil|
          in_reserve_window(timezone: timezone || User::DEFAULT_TIMEZONE)
            .outstanding
        }

  # Bill payments that will be shown to users viewing their
  #  upcoming bill payments in their Bill Reserve
  scope :for_reserve_list,
        lambda { |include_skipped: true, timezone: nil|
          in_reserve_window(timezone: timezone || User::DEFAULT_TIMEZONE)
            .not_canceled
            .unpaid
            .where(
              status: [
                ::BillPayment::PENDING_STATUS,
                ::BillPayment::PROCESSED_STATUS,
                ::BillPayment::ERROR_STATUS,
                include_skipped ? ::BillPayment::SKIPPED_STATUS : nil
              ].compact
            )
        }

  before_validation :set_bill_idempotency_key
  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?

  before_save :set_status
  before_save :set_original_due_date
  after_save :instrument_save
  after_save :update_bill_reserve_onboarding_status,
             if: :should_update_bill_reserve_onboarding_status?

  enum status: {
    pending: PENDING_STATUS, # just created; default
    processed: PROCESSED_STATUS, # post-creation processing completed
    completed: COMPLETED_STATUS, # TX associated (payable) or due date passed (tracked)
    canceled: CANCELED_STATUS, # system canceled for reissue or parent bill deletion
    skipped: SKIPPED_STATUS, # user skipped this payment
    error: ERROR_STATUS, # autopay transfer errored
    expired: EXPIRED_STATUS # unpaid payments that get culled after X months
  }

  class << self
    def cull_extended_unpaid
      all
        .incomplete
        .where('due_date <= ?', EXPIRATION_GRACE_PERIOD.days.ago)
        .update_all(status: EXPIRED_STATUS,
                    updated_at: Time.current)
    end

    def enqueue_eligible_for_processing
      payable
        .pending
        .pluck(:id)
        .map { |id| BillPayments::ProcessorJob.perform_later(id:) }
    end
  end

  # AKA available to be tagged to a transaction
  def taggable?
    return false if payable?
    return false if bill.smart? && transaction_appeared_at?
    return false if status.in?(UNTAGGABLE_STATUSES)

    true
  end

  def outstanding?
    !canceled_at? && !user_skipped_at? && !transaction_appeared_at? &&
      status.in?([PENDING_STATUS, PROCESSED_STATUS])
  end

  def should_update_prediction_data?
    saved_change_to_amount_in_cents? || saved_change_to_canceled_at? ||
      saved_change_to_transaction_appeared_at? || saved_change_to_payable? ||
      saved_change_to_status?
  end

  def run_predictions
    return false if transfer.present? || payable? || transaction_appeared_at?

    PredictionItem.create(
      source: self,
      amount_in_cents:,
      amount_type: 'debit',
      code: 'BillPayment',
      status: 'active',
      confidence_score: 100,
      account:
    )
  end

  def prediction_update_params
    if transaction_appeared_at || canceled_at || skipped? || payable?
      { expired_at: canceled_at || user_skipped_at || Time.current }
    else
      h = {
        amount_in_cents: -amount_in_cents,
        display_date: due_date,
        expire_on: due_date
      }
      h[:expired_at] = canceled_at if canceled_at
      h
    end
  end

  def update_prediction_data
    return true unless prediction_items.present?

    prediction_items.update(amount_in_cents:)
    prediction_items.map do |pi|
      next unless prediction_update_params.keys.present?

      if saved_change_to_user_skipped_at? && !user_skipped_at?
        pi.possible_trans.update(expired_at: nil)
      end
      pi
        .possible_trans
        .not_expired
        .map { |pt| pt.update(prediction_update_params) }
    end
  end

  def paid?
    transfer.present? && transfer.transaction_appeared_at?
  end

  def valid_status_change?(new_status)
    return true if error? && new_status.in?([SKIPPED_STATUS, COMPLETED_STATUS])
    return false unless editable?
    return false if trans.exists?

    if completed? || processed?
      new_status.in?([SKIPPED_STATUS, PENDING_STATUS])
    elsif skipped?
      new_status.in?([PENDING_STATUS, COMPLETED_STATUS])
    elsif pending?
      new_status.in?([COMPLETED_STATUS, SKIPPED_STATUS])
    else
      false
    end
  end

  def payment_status
    if editable?
      "You can edit this #{payment_method} payment's note."
    elsif transfer.blank?
      ''
    elsif error? || transfer.status == Transfer::ERRORED_STATUS ||
          (
            transfer.status == Transfer::CANCELED_STATUS &&
              !transfer.canceled_by_user?
          )
      if transfer.error_category == 'funds'
        'Your balance was below the payment amount. Add funds to Zeta and try again.'
      else
        "There was an error with your #{payment_method} payment."
      end
    elsif canceled? || transfer.status == Transfer::CANCELED_STATUS
      if payable?
        "This #{payment_method} payment has been canceled. You will need to make this payment directly."
      else
        'This payment has been canceled.'
      end
    elsif transfer.provider == Transfer::CHECK_ISSUE_KEY &&
          transfer.status == Transfer::CLEARED_STATUS
      clearance_at =
        if transfer.cleared_at?
          " on #{transfer.cleared_at.to_fs(:month_day_and_year)}"
        else
          ''
        end
      "This check was cashed#{clearance_at}."
    elsif transfer.status.in?(Transfer::FAILED_STATUSES)
      "There was an error with your #{payment_method} payment."
    elsif (
          transfer.provider == Transfer::CHECK_ISSUE_KEY &&
            transfer.status == 'sent'
        ) || transfer.process_on <= Date.current || transfer.processed_at?
      arrival_estimate =
        if check?
          "between #{completion_estimator.from.to_fs(:month_day_and_year)} and #{completion_estimator.to.to_fs(:month_day_and_year)}"
        else
          "on #{completion_estimator.from.to_fs(:month_day_and_year)}"
        end
      "This #{payment_method} payment is on its way.\nIt's estimated to arrive #{arrival_estimate}."
    elsif transfer.status.in?(Transfer::COMPLETED_STATUSES)
      'Here’s a snapshot of your past transfer.'
    end
  end

  def payment_method
    return 'tracked' unless payable?

    if ach?
      'ACH'
    elsif check?
      'check'
    end
  end

  def ach?
    @is_ach ||= bill.counterparty.ach?
  end

  def check?
    @is_check ||= bill.counterparty.check?
  end

  def canceled_by_user?
    canceler_id.present?
  end

  def editable?
    return false if
      transaction_appeared_at? ||
      canceled? ||
      error? ||
      expired? ||
      due_date.before?(30.days.ago)
    return true unless payable?

    if transfer.present?
      if transfer.status.in?(
        [Transfer::CANCELED_STATUS, Transfer::ERRORED_STATUS]
      ) || transfer.processed_at?
        return false
      end

      transfer.process_on > Date.current && transfer.tp_id.nil?
    else
      true
    end
  end

  def set_bill_idempotency_key
    return if bill_idempotency_key.present?

    self.bill_idempotency_key =
      if bill_id
        Digest::MD5.hexdigest("bill-#{bill_id}-date-#{due_date}")
      else
        SecureRandom.hex
      end
  end

  def incomplete?
    status.in?([PENDING_STATUS, PROCESSED_STATUS])
  end

  def set_status
    return unless will_save_change_to_transaction_appeared_at?

    new_status =
      if transaction_appeared_at.present? && !status.in?(COMPLETED_STATUSES)
        COMPLETED_STATUS
      elsif transaction_appeared_at.nil? && status == COMPLETED_STATUS
        if due_date < account.bill_reserve_window.first
          EXPIRED_STATUS
        else
          PROCESSED_STATUS
        end
      end

    assign_attributes(status: new_status) if new_status.present?
  end

  def set_original_due_date
    return unless original_due_date.blank?

    assign_attributes(original_due_date: due_date)
  end

  def mark_skipped(skipped_by: nil)
    return true if skipped?

    unless transfer&.status == Transfer::ERRORED_STATUS ||
           cancel_related_transfer(canceler: skipped_by)
      return false
    end

    update(
      user_skipped_at: Time.current,
      skipped_by:,
      status: SKIPPED_STATUS
    )

    bill.create_upcoming_payments if bill && bill&.active?
    true
  end

  def mark_unskipped
    return false if payable?
    return true unless skipped?

    update(user_skipped_at: nil, skipped_by: nil, status: PENDING_STATUS)
    bill.create_upcoming_payments if bill && bill&.active?

    true
  end

  def mark_canceled(canceler: nil)
    return true if canceled?
    return false unless cancel_related_transfer(canceler:)

    update(
      canceled_at: Time.current,
      canceler:,
      status: CANCELED_STATUS,
      bill_idempotency_key:
        bill_id ? "#{bill_idempotency_key}-canceled-#{Time.now.to_i}" : nil
    )

    bill.create_upcoming_payments if bill && bill&.active?
    true
  end

  def mark_errored(reason:)
    return true if error?

    update(
      error_message: reason,
      status: ERROR_STATUS,
      bill_idempotency_key:
        bill_id ? "#{bill_idempotency_key}-errored-#{Time.now.to_i}" : nil
    )
  end

  def instrument_save
    if bill&.valid?
      bill.refresh_cached_schedule
      bill.instrument_bill_reserve_update
    end

    Sockets::Deliverer.new(
      obj: bill,
      event: Sockets::Deliverer::EVENTS[:bill_update]
    ).process
  end

  def should_update_bill_reserve_onboarding_status?
    saved_change_to_amount_in_cents? ||
      saved_change_to_due_date? ||
      saved_change_to_status?
  end

  def update_bill_reserve_onboarding_status
    account.users.each do |user|
      user.update_bill_reserve_onboarding_status(account)
    end
  end

  def completion_estimator
    return unless transfer.present?

    @completion_estimator ||=
      Payments::CompletionEstimator.new(
        send_on: transfer.process_on,
        payment_method: transfer.provider,
        service: transfer.service
      )
  end

  def underfunded?
    return false unless in_reserve_window?
    return false if bill.blank?

    case bill.reserve_mode
    when Bill.reserve_modes[:smart]
      available_smart_reserve_balance < amount_in_cents
    when Bill.reserve_modes[:manual]
      reserved_in_cents < amount_in_cents
    end
  end

  def underfunded_breadline?
    return false unless in_reserve_window?
    return false unless outstanding?
    return false unless bill.manual_reserve? && bill.bill_reserve.present?

    ::BillPayments::ProgressCalculator.new(self).underfunded?
  end

  # NOTE: this amount is calculated for the _parent bill,_ not just this payment
  def catch_up_amount_in_cents
    return if status.in?(COMPLETED_STATUSES)
    return unless bill.manual_reserve? && bill.bill_reserve.present?

    ::AutomationInstances::DisbursementCalculators::CatchUp.new(
      bill:,
      target_date: due_date
    ).amount_in_cents
  end

  def reserved_in_cents
    return 0 unless bill.present?

    if bill.smart_reserve?
      in_reserve_window? && !skipped? ? available_smart_reserve_balance : 0
    else
      available_flex_reserve_balance
    end
  end

  def in_reserve_window?
    account.bill_reserve_window.cover? due_date
  end

  def on_track?
    return false unless in_reserve_window?
    return !underfunded_breadline? if bill.manual_reserve?

    !underfunded?
  end

  def sibling_payments_in_reserve_window(timezone: User::DEFAULT_TIMEZONE)
    @sibling_payments_in_reserve_window ||=
      account
      .bill_payments
      .for_reserve_target(timezone:)
      .joins(:bill)
      .where(bills: { reserve_mode: bill.reserve_mode })
      .merge(Bill.active)
      .where('due_date <= ?', due_date)
  end

  def autopay_transfer_creation_params
    ::BillPayments::RelatedTransferCreator.new(bill_payment: self)
                                          .creation_params
  end

  private

  def preceding_payment_amount
    @preceding_payment_amount ||=
      sibling_payments_in_reserve_window
      .select do |bp|
        next if bp&.bill&.manual_reserve? && bp.bill_id != bill_id

        bp.id != id && (bp.due_date != due_date || bp.created_at < created_at)
      end
        .sum(&:amount_in_cents) || 0
  end

  def available_flex_reserve_balance
    [
      [
        (bill.bill_reserve&.balance_in_cents || 0) - preceding_payment_amount,
        0
      ].max,
      amount_in_cents
    ].min
  end

  def available_smart_reserve_balance
    available_to_reserve = [
      (account.balances.checking_balance || 0) - preceding_payment_amount,
      0
    ].max
    [available_to_reserve, amount_in_cents].min
  end

  def cancel_related_transfer(canceler: nil)
    return true if transfer.blank?

    if transfer.status != Transfer::CANCELED_STATUS
      transfer.cancel!(
        by_user: canceler.present?,
        error_message: 'This bill payment has been canceled'
      )
    end

    transfer.reload.status == Transfer::CANCELED_STATUS
  end
end
