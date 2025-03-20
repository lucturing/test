# == Schema Information
#
# Table name: bills
#
#  id                              :bigint           not null, primary key
#  amount_basis                    :string
#  amount_in_cents                 :integer          not null
#  autopay                         :boolean          default(FALSE)
#  autopay_enabled_at              :datetime
#  cached_schedule                 :jsonb
#  category                        :string
#  day_one                         :integer          not null
#  day_two                         :integer
#  deleted_at                      :datetime
#  emoji                           :string           default("🦄"), not null
#  frequency                       :string           default("monthly"), not null
#  from_type                       :string
#  month_one                       :integer
#  month_two                       :integer
#  name                            :string           not null
#  notes                           :text
#  reserve_mode                    :string           default("smart"), not null
#  source_type                     :string
#  split_data                      :jsonb            not null
#  starts_on                       :date             not null
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer          not null
#  bureau_vendor_id                :integer
#  counterparty_id                 :bigint
#  creator_id                      :integer          not null
#  deleter_id                      :integer
#  deprecated_bill_counterparty_id :integer
#  from_id                         :bigint
#  original_bill_id                :integer
#  source_id                       :integer
#
# Indexes
#
#  index_bills_on_account_id                 (account_id)
#  index_bills_on_autopay_enabled_at         (autopay_enabled_at)
#  index_bills_on_bureau_vendor_id           (bureau_vendor_id)
#  index_bills_on_cached_schedule            (cached_schedule) USING gin
#  index_bills_on_counterparty_id            (counterparty_id)
#  index_bills_on_deleted_at                 (deleted_at)
#  index_bills_on_from                       (from_type,from_id)
#  index_bills_on_source_id                  (source_id)
#  index_bills_on_source_type_and_source_id  (source_type,source_id)
#
class Bill < ApplicationRecord
  include Migratable
  include CachedSchedulable

  SMART_RESERVE_SETUP_FTE = 'billReserveSetup'
  FLEX_RESERVE_SETUP_FTE = 'flexReserveSetup'

  FREQUENCY_OPTIONS = %w[
    onetime
    weekly
    every_other_week
    semi_monthly
    monthly
    every_other_month
    quarterly
    semi_yearly
    yearly
  ]

  enum reserve_mode: { smart: 'smart', manual: 'manual' }

  belongs_to :account
  has_many :users, through: :account
  has_one :team, through: :account
  belongs_to :creator, class_name: 'User'
  belongs_to :deleter, class_name: 'User', optional: true
  belongs_to :counterparty, optional: true
  has_one :conversation, as: :source
  has_many :comments, through: :conversation
  has_many :user_notes, as: :source, class_name: 'Note'

  # @TODO - remove this once 4.0.3 is the dominant version
  belongs_to :bill_counterparty,
             optional: true,
             foreign_key: :deprecated_bill_counterparty_id
  belongs_to :source, polymorphic: true, optional: true
  belongs_to :from, polymorphic: true, optional: true
  has_many :bill_payments do
    def next_in_window(timezone: User::DEFAULT_TIMEZONE)
      for_reserve_target(timezone:).order(due_date: :asc).first
    end
  end
  has_one :bill_reserve
  has_one :next_outstanding_bill_payment,
          -> { earliest(scope: outstanding) },
          class_name: BillPayment.name

  validates :frequency, inclusion: FREQUENCY_OPTIONS

  validates_presence_of :amount_in_cents,
                        :day_one,
                        :frequency,
                        :name,
                        :starts_on,
                        :account_id,
                        :creator_id

  validates_presence_of :counterparty, :from, if: :autopay?

  after_create_commit :create_upcoming_payments
  after_create_commit :generate_bill_reserve
  after_create_commit :update_feature_adoption_level
  after_save_commit :update_bill_reserve, if: :saved_change_to_reserve_mode?
  after_save_commit :mark_fte_seen
  after_save_commit :update_prediction_data, if: :saved_change_to_name?
  after_save_commit :update_bill_reserve_onboarding_status,
             if: :should_update_bill_reserve_onboarding_status?
  after_save_commit :instrument_bill_reserve_update,
             if: :instrument_funding_options_update?

  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :active, -> { where(deleted_at: nil) }
  scope :liabilities,
        -> { where.not(source_id: nil).where(source_type: 'ExternalAccount') }
  scope :flex, -> { where(reserve_mode: 'manual') }

  # TODO: Remove once we're ordering paginated bills by `position`
  scope :with_next_outstanding_bill_payment,
        lambda { |optional: false|
          if optional
            joins(:bill_payments).merge(BillPayment.earliest)
          else
            joins(:bill_payments).merge(
              BillPayment.earliest(scope: BillPayment.outstanding)
            )
          end
        }

  def self.enqueue_future_payment_creation
    all
      .active
      .joins(:bill_payments)
      .where(bill_payments: { due_date: [Date.current, 1.day.ago.to_date] })
      .pluck(:id)
      .map { |id| Bills::EnsureUpcomingPaymentsJob.perform_later(bill_id: id) }
  end

  def update_feature_adoption_level
    account.update(has_had_bill: true) unless account.has_had_bill?

    Teams::FeatureAdoptionLevel.update(team:) if team
  end

  def active?
    deleted_at.nil?
  end

  def smart_reserve?
    reserve_mode == 'smart'
  end

  def manual_reserve?
    reserve_mode == 'manual'
  end

  def automated?
    bill_reserve&.incoming_automations&.exists?
  end

  def generate_bill_reserve
    return unless manual_reserve?
    return if bill_reserve.present?

    create_bill_reserve(
      creator:,
      account:,
      purpose: BillReserve::PURPOSE,
      nickname: name
    )
  end

  def update_bill_reserve
    Bills::ConvertBillReserve.new(bill: self).process
  end

  def mark_fte_seen
    # ensures both partners get the same experience once a bill has been created for a given account
    fte = smart_reserve? ? SMART_RESERVE_SETUP_FTE : FLEX_RESERVE_SETUP_FTE
    users.each { |u| u.mark_fte_seen(fte) }
  end

  def unsynced_payment_fallback_amount_in_cents
    if amount_basis.in?(%w[current other])
      next_credit_card_payment_amount_in_cents
    else
      source.minimum_payment_amount_in_cents
    end
  end

  def next_credit_card_payment_amount_in_cents
    return nil unless linked_liability?

    amt =
      if amount_basis == 'current'
        source.balance_in_cents
      elsif amount_basis == 'minimum'
        source.minimum_payment_amount_in_cents
      elsif amount_basis == 'statement'
        source.last_statement_balance_in_cents
      elsif amount_basis == 'other'
        amount_in_cents
      end.to_i
    amt < 0 ? 0 : amt
  end

  def linked_liability?
    source_type == 'ExternalAccount'
  end

  def can_be_commented_on_by?(user)
    users.pluck(:id).map(&:to_s).include?(user.id.to_s)
  end

  def convo_title
    name
  end

  def create_upcoming_payments
    return false unless active? && valid?

    if linked_liability?
      Bills::CreditCardPaymentUpserter.new(bill: self).process
    else
      Bills::PaymentCreator.new(bill: self).process
    end.tap do
      refresh_cached_schedule
      instrument_bill_reserve_update
    end
  end

  def schedule
    cached_schedule.presence ||
      Bills::PaymentCreator.new(bill: self).payment_schedule
  end

  def schedule_calc
    @schedule_calc ||= Bills::PaymentCreator.new(bill: self).schedule_calc
  end

  # This date tells the user when they'll need to pay their bill
  # next, regardless of it being in their reserve window
  def next_unpaid_due_date
    next_outstanding_bill_payment&.due_date ||
      recurring_sched.date_after(
        date: [
          bill_payments.all_complete_statuses.maximum(:due_date),
          account.bill_reserve_window_end
        ].compact.max
      )
  end

  def should_refresh_cached_schedule?
    valid? && active?
  end

  # To be used to show dates to the user in the app.
  # Does not show dates from before this month.
  def historical_and_upcoming_schedule
    original_existing_dates =
      existing_payments.pluck(:original_due_date).map(&:to_date)
    (
      existing_payments.pluck(:due_date) +
        (recurring_sched.list - original_existing_dates)
    ).sort.uniq
  end

  def existing_payments
    bill_payments.not_canceled.where(
      'due_date > ?',
      Date.current - BillPayment::EXPIRATION_GRACE_PERIOD.days
    )
  end

  def not_user_canceled_upcoming_payments
    bill_payments
      .where(
        status: [BillPayment::CANCELED_STATUS, BillPayment::SKIPPED_STATUS]
      )
      .where(canceler_id: nil)
  end

  def associatable_bill_payments(timezone: nil)
    bill_payments
      .eligible_for_transaction_association(
        include_paid: true,
        timezone: timezone || User::DEFAULT_TIMEZONE
      )
      .where(due_date: 1.month.ago.to_date..6.months.from_now)
  end

  # Keep around for the old stuff
  def upcoming_or_uncashed_bill_payments
    bill_payments
      .incomplete
      .where(due_date: 1.month.ago.to_date..account.bill_reserve_window_end)
      .not_canceled
      .unpaid
  end

  def bill_payments_for_reserve_list(include_skipped: false, timezone: nil)
    bill_payments.for_reserve_list(
      include_skipped:,
      timezone:
    )
  end

  def reserve_target_in_cents
    if has_outstanding_payments_in_window?
      # show the sum of all outstanding payments
      bill_payments.for_reserve_target.sum(&:amount_in_cents)
    else
      # Default to bill amount for bills without payments in the current window
      amount_in_cents
    end
  end

  def has_outstanding_payments_in_window?
    bill_payments.for_reserve_target.any?
  end

  def underfunded?
    has_outstanding_payments_in_window? &&
      bill_payments.for_reserve_target.any?(&:underfunded?)
  end

  def underfunded_breadline?
    return unless manual_reserve? && bill_reserve.present?

    ::Bills::Progress.new(self).underfunded?
  end

  def catch_up_amount_in_cents(target_date: nil)
    return unless has_outstanding_payments_in_window?
    return unless manual_reserve? && bill_reserve.present?

    target = target_date || next_unpaid_due_date
    ::AutomationInstances::DisbursementCalculators::CatchUp.new(
      bill: self,
      target_date: target
    ).amount_in_cents
  end

  def update_amount_for_upcoming_payments(
    amount_in_cents:,
    user: nil,
    starting_from: starts_on
  )
    # leave the past alone
    starting_from = [Date.current, starting_from].max
    bill_payments
      .incomplete
      .or(bill_payments.skipped.tracked)
      .without_processed_transfer
      .not_canceled
      .unpaid
      .where('due_date >= ?', starting_from)
      .map do |bp|
        BillPayments::Editor.new(
          bill_payment: bp,
          amount_in_cents:
        ).process
      end
  end

  def cancel_upcoming_payments(user: nil, starting_from: starts_on)
    # leave the past alone
    starting_from = [Date.current, starting_from].max
    bill_payments
      .incomplete
      .or(bill_payments.skipped)
      .without_processed_transfer
      .not_canceled
      .unpaid
      .where('due_date >= ?', starting_from)
      .map { |bp| bp.mark_canceled(canceler: user) }
  end

  def reissue_upcoming_payments(user: nil, starting_from: nil)
    return false unless active?

    if linked_liability?
      Bills::CreditCardPaymentUpserter.new(bill: self).process
    else
      cancel_upcoming_payments(user:, starting_from:)
      Bills::PaymentCreator.new(
        bill: self,
        reissue: true,
        starting_from:
      ).process
    end
  end

  def next_autopay_bill_payment
    bill_payments
      .not_canceled
      .not_skipped
      .payable
      .unpaid
      .where('due_date >= ?', Date.current)
      .order(:due_date)
      .first
  end

  def recurring_sched
    RecurringSchedule.new(obj: self)
  end

  def instrument_funding_options_update?
    saved_change_to_amount_in_cents? || saved_change_to_name? ||
      saved_change_to_emoji? || saved_change_to_reserve_mode?
  end

  def instrument_bill_reserve_update
    Sockets::Deliverer.new(
      obj: self,
      event: Sockets::Deliverer::EVENTS[:bill_update]
    ).process
  end

  def should_update_bill_reserve_onboarding_status?
    saved_change_to_reserve_mode? || saved_change_to_deleted_at?
  end

  def update_bill_reserve_onboarding_status
    account.users.each do |user|
      user.update_bill_reserve_onboarding_status(account)
    end
  end

  def update_prediction_data
    PossibleTran
      .not_expired
      .joins(:prediction_item)
      .where(prediction_item: { source: bill_payments })
      .update_all(name:,
                  updated_at: Time.current)
  end
end
