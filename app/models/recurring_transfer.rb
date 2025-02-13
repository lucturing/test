# == Schema Information
#
# Table name: recurring_transfers
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  day_one         :integer
#  day_two         :integer
#  deleted_at      :datetime
#  frequency       :string           not null
#  from_type       :string           not null
#  limit_type      :string
#  month_one       :integer
#  month_two       :integer
#  provider        :string
#  starts_at       :datetime         not null
#  to_type         :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer
#  creator_id      :integer          not null
#  deleted_by_id   :integer
#  from_id         :integer          not null
#  to_id           :integer          not null
#
# Indexes
#
#  index_recurring_transfers_on_account_id             (account_id)
#  index_recurring_transfers_on_creator_id             (creator_id)
#  index_recurring_transfers_on_frequency              (frequency)
#  index_recurring_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_recurring_transfers_on_provider               (provider)
#  index_recurring_transfers_on_to_id_and_to_type      (to_id,to_type)
#

class RecurringTransfer < ApplicationRecord
  attr_accessor :service # needed for common interface

  include Migratable
  include Transferrable

  belongs_to :creator, class_name: 'User', optional: true
  belongs_to :account

  has_many :transfers
  has_many :trans, through: :transfers
  has_many :automations, as: :source

  scope :not_deleted, -> { where(deleted_at: nil) }

  validates_presence_of :frequency, :creator_id

  VALID_RELATIONSHIP_CLASSES = %w[
    Counterparty
    Account
    Subaccount
    Goal
    BillReserve
  ]

  FREQUENCY_OPTIONS = %w[
    onetime
    daily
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

  def zeta_pay?
    # TODO: If we allow recurring transfers to be created
    # from Zeta Pay, we'll need to update this method.
    false
  end

  def bypass_ach_limit?
    false
  end

  def transfer_type
    return :book if internal_book?
    return :credit if from_type == 'Counterparty'

    :debit if to_type == 'Counterparty'
  end

  def ensure_start_date
    self.starts_at = Time.now.utc unless starts_at.present?
  end

  def starts_on
    starts_at.to_date
  end

  def active?
    deleted_at.nil?
  end

  def humanized_frequency
    frequency.humanize(capitalize: false)
  end

  def next_transfer
    transfers
      .where('process_on >= ?', Date.current)
      .where.not(status: Transfer::SUBMITTED_STATUSES)
      .order(process_on: :asc)
      .first
  end

  def schedule_calc
    RecurringSchedule.new(obj: self)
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

    create_transfer(date)
  end

  def create_next_transfer
    return false unless active?

    date = schedule_calc.next_date

    # dont include todays date in duplicate checking as this is called while processing
    # transfers, and we need it to create the next date in the sequence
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
    create_transfer(date)
  end

  private

  def create_transfer(date)
    meta_deriver =
      Transfers::MetaDeriver.new(
        from_type:,
        from_id:,
        user: creator,
        account:
      )

    xfer =
      transfers.create(
        amount_in_cents:,
        from:,
        to:,
        process_on: date,
        creator:,
        service: meta_deriver.derived_service,
        require_balance_check: meta_deriver.require_balance_check
      )
  end
end
