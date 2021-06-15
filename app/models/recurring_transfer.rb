# == Schema Information
#
# Table name: recurring_transfers
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  canary_reviewer_type :integer
#  day_one              :integer
#  day_two              :integer
#  deleted_at           :datetime
#  frequency            :string           not null
#  from_type            :string           not null
#  month_one            :integer
#  month_two            :integer
#  starts_at            :datetime         not null
#  to_type              :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  canary_reviewer_id   :integer
#  creator_id           :integer          not null
#  deleted_by_id        :integer
#  from_id              :integer          not null
#  to_id                :integer          not null
#
# Indexes
#
#  index_recurring_transfers_on_creator_id             (creator_id)
#  index_recurring_transfers_on_frequency              (frequency)
#  index_recurring_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_recurring_transfers_on_to_id_and_to_type      (to_id,to_type)
#  recur_transfers_canary_reviewed                     (canary_reviewer_id,canary_reviewer_type)
#

class RecurringTransfer < ApplicationRecord
  include Canaryable
  belongs_to :from, polymorphic: true
  belongs_to :to, polymorphic: true
  belongs_to :creator, class_name: 'User', optional: true
  has_many :disbursements, as: :source

  has_many :transfers

  validates_presence_of :amount_in_cents,
                        :frequency,
                        :from_type,
                        :from_id,
                        :to_type,
                        :to_id,
                        :creator_id

  VALID_RELATIONSHIP_CLASSES = %w[Counterparty Account Goal]

  FREQUENCY_OPTIONS = %w[
    onetime
    weekly
    every_other_week
    semi_monthly
    monthly
    quarterly
    semi_yearly
    yearly
  ]
  validates :frequency, inclusion: FREQUENCY_OPTIONS

  before_create :ensure_start_date
  after_create :create_next_transfer

  scope :active, -> { where(deleted_at: nil) }

  def transfer_type
    return :book if book?
    return :credit if from_type == 'Counterparty'
    return :debit if to_type == 'Counterparty'
  end

  def daily_transfer_limit
    return nil if book?
    if transfer_type == :credit
      Accounts::TransferVelocityComparator::CREDIT_LIMIT_IN_CENTS
    else
      Accounts::TransferVelocityComparator::DEBIT_LIMIT_IN_CENTS
    end
  end

  def ensure_start_date
    self.starts_at = Time.now.utc unless starts_at.present?
  end

  def active?
    deleted_at.nil?
  end

  def next_transfer
    transfers.where('process_on >= ?', Date.current).where.not(
      status: Transfer::SUBMITTED_STATUSES
    ).order(process_on: :asc).first
  end

  def schedule_calc
    RecurringTransfers::Schedule.new(recurring_transfer: self)
  end

  def involved_account
    if to_type == 'Account'
      to
    elsif from_type == 'Account'
      from
    elsif to_type == 'Goal'
      to.account
    elsif from_type == 'Goal'
      from.account
    else
      nil
    end
  end

  def create_next_transfer_from_skip
    dates = schedule_calc.list
    idx = 0
    date = dates[idx]
    while idx < dates.length &&
            Transfer.where(recurring_transfer_id: id, process_on: date).exists?
      idx += 1
      date = dates[idx]
    end

    transfers.create(
      amount_in_cents: amount_in_cents,
      from: from,
      to: to,
      process_on: date,
      creator: creator,
      service: Transfer::DEFAULT_SERVICE
    )
  end

  def create_next_transfer
    return false unless active?
    date = schedule_calc.next_date
    if !date ||
         (
           date == Date.current &&
             Transfer.exists?(recurring_transfer_id: id, process_on: date)
         )
      date = schedule_calc.date_after_next
    end

    existing = Transfer.find_by(recurring_transfer_id: id, process_on: date)
    return false if existing && existing.status != 'canceled'

    if existing
      date = schedule_calc.date_after_next

      if Transfer.exists?(recurring_transfer_id: id, process_on: date)
        return false
      end
    end

    use_sameday =
      from_type == 'Counterparty' &&
        Transfer.where(
          creator_id: involved_account.user_ids, from_type: 'Counterparty'
        ).empty?

    xfer =
      transfers.create(
        amount_in_cents: amount_in_cents,
        from: from,
        to: to,
        process_on: date,
        creator: creator,
        service:
          use_sameday ? Transfer::SAMEDAY_SERVICE : Transfer::DEFAULT_SERVICE
      )
  end

  def book?
    valid_transferrables = %w[Account Goal]
    ![from_type, to_type].include?('Counterparty') &&
      from_type.in?(valid_transferrables) && to_type.in?(valid_transferrables)
  end
end
