# == Schema Information
#
# Table name: transfers
#
<<<<<<< HEAD
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  canceled_at              :datetime
#  canceled_by_user         :boolean          default(FALSE)
#  completion_estimate      :date
#  context                  :string           default("transfer"), not null
#  counterparty_notified_at :datetime
#  creator_type             :string           not null
#  effective_date           :date
#  error_message            :string
#  from_type                :string           not null
#  idempotency_key          :string           not null
#  notes                    :text
#  process_at               :datetime
#  process_now              :boolean          default(FALSE), not null
#  process_on               :date
#  processed_at             :datetime
#  service                  :string           not null
#  status                   :string           default("hold"), not null
#  to_type                  :string           not null
#  tp_error                 :string
#  transaction_appeared_at  :datetime
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  recurring_transfer_id    :integer
#  to_id                    :integer          not null
#  tp_id                    :string
=======
#  id                              :bigint           not null, primary key
#  amount_in_cents                 :integer          not null
#  canceled_at                     :datetime
#  canceled_by_user                :boolean          default(FALSE)
#  completion_estimate             :date
#  context                         :string           default("transfer"), not null
#  counterparty_notified_at        :datetime
#  creator_type                    :string           not null
#  effective_date                  :date
#  error_message                   :string
#  from_type                       :string           not null
#  idempotency_key                 :string           not null
#  notes                           :text
#  process_at                      :datetime
#  process_now                     :boolean          default(FALSE), not null
#  process_on                      :date
#  processed_at                    :datetime
#  provider                        :string           not null
#  service                         :string           not null
#  source_ownership_overrider_type :string
#  status                          :string           default("hold"), not null
#  to_type                         :string           not null
#  tp_error                        :string
#  transaction_appeared_at         :datetime
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer
#  creator_id                      :integer          not null
#  from_id                         :integer          not null
#  recurring_transfer_id           :integer
#  source_ownership_overrider_id   :integer
#  to_id                           :integer          not null
#  tp_id                           :string
>>>>>>> 572f0011719072d7020586153f1a53a2b2f9bbf9
#
# Indexes
#
#  index_transfers_on_account_id                   (account_id)
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_context                      (context)
#  index_transfers_on_counterparty_notified_at     (counterparty_notified_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_idempotency_key              (idempotency_key) UNIQUE
#  index_transfers_on_process_at                   (process_at)
#  index_transfers_on_process_on                   (process_on)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#  index_transfers_on_transaction_appeared_at      (transaction_appeared_at)
#

class Transfer < ApplicationRecord
  attr_accessor :skip_notifications

  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true
  belongs_to :recurring_transfer, optional: true
  belongs_to :creator, optional: true, polymorphic: true
  belongs_to :account, optional: true
  has_many :trans
  has_many :disbursements, as: :source
  has_many :pending_disbursements, as: :source
  has_many :prediction_items, as: :source, dependent: :destroy

  validates_presence_of :from_id,
                        :from_type,
                        :to_id,
                        :to_type,
                        :amount_in_cents,
                        :service,
                        :creator_id,
                        :creator_type

  validates :amount_in_cents, numericality: { greater_than_or_equal_to: 0 }

  CANCELED_STATUS = 'canceled'
  SUBMITTED_STATUSES = %w[pending canceled processing sent returned error]
  DEFAULT_SERVICE = 'standard'
  SAMEDAY_SERVICE = 'sameday'

  DEFAULT_SEC_CODE = 'web'
  COMPLETED_STATUSES = %w[canceled sent returned error]

  scope :unprocessed,
        lambda {
          where(processed_at: nil, tp_id: nil)
            .where
            .not(status: SUBMITTED_STATUSES)
        }
  scope :processed, -> { where.not(processed_at: nil) }
  scope :not_completed, -> { where.not(status: COMPLETED_STATUSES) }
  scope :not_canceled, -> { where.not(status: CANCELED_STATUS) }
  scope :standard, -> { where(service: DEFAULT_SERVICE) }
  scope :sameday, -> { where(service: SAMEDAY_SERVICE) }
  scope :canceled, -> { where(status: CANCELED_STATUS) }

  before_create :estimate_completion
  before_create :ensure_account_id_is_set
  before_save :set_idempotency_key
  after_create :ensure_disbursements
  after_create :notify_creator_partner
  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?

  class << self
    def enqueue_ready_standard_transfers
      book_ids = []
      external_ids = []

      unprocessed
        .not_canceled
        .standard
        .where('process_on <= ?', Date.today)
        .find_each do |xfer|
          if xfer.transfer_type == :book
            book_ids << xfer.id
          else
            external_ids << xfer.id
          end

          Transfers::SubmittalJob.perform_later(transfer_id: xfer.id)
        end

      Canary::Feeder.trigger(
        'transfers.standard_batch_enqueued',
        { book_ids: book_ids, external_ids: external_ids }
      )

      canceled_recurring_instance_ids =
        Transfer
          .canceled
          .where
          .not(recurring_transfer_id: nil)
          .where(process_on: [5.day.ago.to_date, Date.today])
          .pluck(:recurring_transfer_id)
      Canary::Feeder.trigger(
        'transfers.standard_batch_canceled_check',
        { ids: canceled_recurring_instance_ids }
      )
    end

    def enqueue_ready_sameday_transfers
      xfers =
        unprocessed.not_canceled.sameday.where('process_on <= ?', Date.today)
      xfers.find_each do |xfer|
        Transfers::SubmittalJob.perform_later(transfer_id: xfer.id)
      end
      Canary::Feeder.trigger(
        'transfers.sameday_batch_enqueued',
        { ids: xfers.pluck(:id) }
      )
    end

    def enqueue_status_checks
      where
        .not(processed_at: nil)
        .where
        .not(tp_id: nil)
        .where
        .not(status: COMPLETED_STATUSES)
        .pluck(:id)
        .map { |id| Transfers::StatusUpdaterJob.perform_later(transfer_id: id) }
      where
        .not(processed_at: nil)
        .where
        .not(tp_id: nil)
        .where(status: 'sent')
        .where('processed_at >= ?', 10.days.ago)
        .pluck(:id)
        .map { |id| Transfers::StatusUpdaterJob.perform_later(transfer_id: id) }
    end

    def external_for_account_on_hold(account:)
      Transfer
        .where(from_type: 'Counterparty', to: account)
        .or(Transfer.where(from_type: 'Counterparty', to: account.goals))
        .where(status: %w[pending sent])
        .where('completion_estimate > ?', Date.today)
    end
  end

  def ensure_account_id_is_set
    return if account_id
    self.account_id = involved_account.id
  end

  def set_idempotency_key
    self.idempotency_key = SecureRandom.hex unless idempotency_key.present?
  end

  def should_update_prediction_data?
    saved_change_to_amount_in_cents? || saved_change_to_completion_estimate? ||
      saved_change_to_status? || saved_change_to_transaction_appeared_at?
  end

  def for_goal?(id:)
    return true if to_type == 'Goal' && to_id == id.to_i
    return true if from_type == 'Goal' && from_id == id.to_i
    return false if disbursements.none?
    is_for = false
    disbursements
      .first
      .effects
      .map do |e|
        is_for = true if e['to_type'] == 'Goal' && e['to_id'].to_i == id.to_i
      end
    is_for
  end

  def can_process_now?
    return false unless process_on.present?
    process_on <= Date.today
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
      pending_disbursements.update_all(process_on: completion_estimate)
    end
    self
  end

  def transfer_type
    return :book if book?
    return :credit if from_type == 'Counterparty'
    return :debit if to_type == 'Counterparty'
  end

  # #direction is for the Treasury ACH direction, which is the inverse of the way
  # we utilize direction for business logic for non-book transfers.
  def account_direction
    if book?
      direction
    elsif to_type == 'Counterparty'
      'debit'
    elsif from_type == 'Counterparty'
      'credit'
    end
  end

  def daily_transfer_limit
    return nil if book?
    if transfer_type == :credit
      Accounts::TransferVelocityComparator::CREDIT_LIMIT_IN_CENTS
    else
      Accounts::TransferVelocityComparator::DEBIT_LIMIT_IN_CENTS
    end
  end

  def frequency
    recurring_transfer ? recurring_transfer.frequency : 'onetime'
  end

  def editable?
    !processed_at.present?
  end

  def error_category
    return nil unless status.in?(%w[canceled error returned])
    return nil if status == 'canceled' && canceled_by_user

    if error_message.to_s.include?('counterparty')
      'counterparty'
    elsif error_message.to_s.include?('fund') ||
          tp_error.to_s == 'non-sufficient funds'
      'funds'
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

  def update_from_tp
    return false unless tp_id
    Transfers::Updater.new(transfer: self).process
    Accounts::Updater
      .new(account: involved_account)
      .process(force_refresh: true)
  end

  def direction
    return 'credit' if to_type == 'Counterparty'
    return 'debit' if from_type == 'Counterparty'

    if from_type == 'Account' && to.is_a?(Subaccount)
      'credit'
    elsif from.is_a?(Subaccount) && to_type == 'Account'
      'debit'
    else
      'credit'
    end
  end

  # DEPRECATED: Use #account instead
  def involved_account
    if to_type == 'Account'
      to
    elsif from_type == 'Account'
      from
    elsif to.is_a? Subaccount
      to.account
    elsif from.is_a? Subaccount
      from.account
    else
      nil
    end
  end

  def enqueue
    Transfers::SubmittalJob.perform_later(transfer_id: id)
  end

  def vault_client
    return nil if book?
    account.vault_client
  end

  def cancel!(by_user: true)
    return false if status == 'canceled'
    if tp_id && status != 'sent'
      response = vault_client.ach_api.cancel(id: tp_id)
      if response.success?
        update(
          status: 'canceled',
          canceled_at: Time.now.utc,
          canceled_by_user: by_user
        )
      else
        Raven.capture_message(
          "Transfer ##{id} could not be canceled",
          extra: {
            response: response.data.to_h
          }
        )
        return false
      end
    elsif !tp_id
      update(
        status: 'canceled',
        canceled_at: Time.now.utc,
        canceled_by_user: by_user
      )
    end
    if recurring_transfer_id
      Canary::Feeder.trigger(
        'recurring_transfers.next_instance_checker',
        { id: recurring_transfer_id }
      )
    end
  end

  def book?
    valid_transferrables = %w[Account Subaccount Goal]
    ![from_type, to_type].include?('Counterparty') &&
      from_type.in?(valid_transferrables) && to_type.in?(valid_transferrables)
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

  def notify_creator_partner
    return if skip_notifications
    return unless persisted?
    return unless creator.partner && !book?

    evt =
      ActivityEvent.new(
        event: Activity::Transfers::Scheduled::EVENT,
        user: creator.partner,
        meta: {
          id: id,
          async: true
        }
      )
    evt if evt.save
  end

  def run_predictions
    return false unless completion_estimate
    return false if transfer_type == :book && process_now
    amount_type =
      if transfer_type == :book
        'credit'
      else
        from_type == 'Counterparty' ? 'credit' : 'debit'
      end

    PredictionItem.create(
      source: self,
      amount_in_cents: amount_in_cents,
      amount_type: amount_type,
      code: 'transfer',
      status: 'active',
      confidence_score: 100,
      account: involved_account
    )
  end

  def update_prediction_data
    if prediction_items.empty? && completion_estimate
      run_predictions
    else
      prediction_items.update(amount_in_cents: amount_in_cents)
      amount_type = from_type == 'Counterparty' ? 'credit' : 'debit'
      prediction_items.map do |pi|
        to_update =
          if status.in?(%w[error returned canceled]) ||
               (transaction_appeared_at && account_direction == 'debit')
            { expired_at: Time.now.utc }
          else
            {
              amount_in_cents:
                amount_type == 'credit' ? amount_in_cents : -amount_in_cents,
              display_date: completion_estimate
            }
          end
        if to_update.keys.present?
          pi.possible_trans.not_expired.update_all(
            to_update.reject { |k, v| !v }
          )
        end
      end
    end
  end

  def external?
    from_type == 'Counterparty' || to_type == 'Counterparty'
  end

  def external_deposit?
    external? && transfer_type == :credit
  end

  def external_withdrawal?
    external? && transfer_type == :debit
  end

  def eligible_for_retry?
    return false unless status.in?(%w[error canceled])
    return false if account.closed?
    [from, to].map do |involved|
      if involved.is_a?(Counterparty)
        involved.usable?
      elsif involved.is_a?(Account)
        !involved.closed?
      elsif involved.is_a? Goal
        involved.active?
      else
        true
      end
    end.include?(false) == false
  end
end
