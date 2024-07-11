# == Schema Information
#
# Table name: limit_restrictions
#
#  id                          :bigint           not null, primary key
#  amount_in_cents             :integer          not null
#  amount_updated_at           :datetime
#  last_synced_at              :datetime
#  limit_type                  :string           not null
#  limited_object_type         :string           not null
#  period                      :string           not null
#  restricted_mccs             :text             default([]), is an Array
#  revert_on                   :date
#  user_set_limit_at           :datetime
#  user_set_restricted_mccs_at :datetime
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  admin_overrider_id          :integer
#  limited_object_id           :integer          not null
#
# Indexes
#
#  index_limit_restrictions_on_limit_type  (limit_type)
#  index_limit_restrictions_on_period      (period)
#  index_limit_restrictions_on_revert_on   (revert_on)
#  unique_limit_restriction_lockout        (limited_object_type,limited_object_id,limit_type,period) UNIQUE
#
class LimitRestriction < ApplicationRecord
  CARD_MAX_LIMIT = 5_000_00 # $5,000

  AUTOMATION_ACH_CREDIT_KEY = 'automation_ach_credit'
  ACH_CREDIT_KEY = 'ach_credit'
  ACH_DEBIT_KEY = 'ach_debit'
  ASTRA_ACH_CREDIT_KEY = 'astra_ach_credit'
  ASTRA_ACH_DEBIT_KEY = 'astra_ach_debit'
  BOOK_KEY = 'book'
  CHECK_ISSUE_KEY = 'check_issue'
  MRDC_KEY = 'mrdc'
  PHYSICAL_CARD_KEY = 'physical_card'
  PHYSICAL_CARD_ATM_WITHDRAWAL_KEY = 'physical_card_atm_withdrawal'
  VIRTUAL_CARD_KEY = 'virtual_card'
  WIRE_KEY = 'wire'
  ZETA_ACH_KEY = 'zeta_ach'
  ZETA_BOOK_KEY = 'zeta_book'
  ZETA_PAY_KEY = 'zeta_pay'

  LIMITED_LIMIT_TYPES = [
    ACH_CREDIT_KEY,
    ACH_DEBIT_KEY,
    ASTRA_ACH_CREDIT_KEY,
    ASTRA_ACH_DEBIT_KEY,
    AUTOMATION_ACH_CREDIT_KEY,
    CHECK_ISSUE_KEY,
    MRDC_KEY,
    WIRE_KEY,
    ZETA_PAY_KEY
  ]
  UNLIMITED_LIMIT_TYPES = [BOOK_KEY, ZETA_ACH_KEY, ZETA_BOOK_KEY]
  ALL_LIMIT_TYPES = (LIMITED_LIMIT_TYPES + UNLIMITED_LIMIT_TYPES).uniq

  PERIOD_DAY = 'day'
  PERIOD_WEEK = 'week'
  PERIOD_MONTH = 'month'

  CARD_VALID_PERIODS = [PERIOD_DAY]

  VALID_PERIODS = [PERIOD_DAY, PERIOD_WEEK, PERIOD_MONTH]
  RISK_UPDATED_CONTEXT = 'risk_score_updated'

  belongs_to :limited_object, polymorphic: true
  belongs_to :admin_overrider, class_name: 'Admin', optional: true
  before_save :set_amount_updated_at, if: :will_save_change_to_amount_in_cents?
  after_save :enqueue_tp_sync, if: :needs_synced?
  after_save :enqueue_backup_tp_sync, if: :needs_synced?
  after_save :update_clients, if: :needs_synced?

  validates_presence_of :amount_in_cents,
                        :limited_object_type,
                        :limited_object_id,
                        :limit_type,
                        :period

  validates :amount_in_cents,
            numericality: {
              only_integer: true,
              greater_than_or_equal_to: 0
            }

  scope :mcc_set_by_system, -> { where(user_set_restricted_mccs_at: nil) }
  scope :mcc_set_by_user, -> { where.not(user_set_restricted_mccs_at: nil) }

  class << self
    def due_for_reverting
      all.where.not(revert_on: nil).where('revert_on <= ?', Date.today)
    end

    def limited_limit_type?(lt)
      unless lt.in?(ALL_LIMIT_TYPES)
        raise Exception.new("#{lt} is not a valid limit type")
      end
      LIMITED_LIMIT_TYPES.include?(lt.to_s.downcase)
    end

    def range_for(period)
      if period == 'day'
        (Date.current - 1.day).beginning_of_day..Date.current.end_of_day
      elsif period == 'week'
        (Date.current - 7.day).beginning_of_day..Date.current.end_of_day
      elsif period == 'month'
        (Date.current - 30.day).beginning_of_day..Date.current.end_of_day
      end
    end

    def unsynced
      where(
        'amount_updated_at > last_synced_at OR (amount_updated_at IS NOT NULL AND last_synced_at IS NULL)'
      ).where(
        limited_object_type: Card.name,
        id:
          Card
            .virtual
            .active
            .joins(:limit_restrictions)
            .select('limit_restrictions.id')
      )
    end
  end

  def needs_synced?
    saved_change_to_amount_in_cents? || saved_change_to_restricted_mccs?
  end

  def enqueue_tp_sync
    ::Limits::SyncJob.perform_later(limit_restriction_id: id)
  end

  def sync
    ::Limits::Sync.new(limit_restriction: self).process
  end

  # redundancy sync just in case.
  def enqueue_backup_tp_sync
    ::Limits::SyncJob
      .set(wait_until: 10.minutes.from_now)
      .perform_later(limit_restriction_id: id)
  end

  def overridden?
    admin_overrider_id.present? || user_set_limit_at.present?
  end

  def mcc_overridden?
    user_set_restricted_mccs_at.present?
  end

  def should_revert?
    revert_on && revert_on <= Date.today
  end

  def update_clients
    return unless limited_object_type == Card.name
    limited_object.account.trigger_client_update
  end

  private

  def set_amount_updated_at
    self.assign_attributes(amount_updated_at: Time.current)
  end
end
