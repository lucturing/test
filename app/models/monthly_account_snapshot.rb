# == Schema Information
#
# Table name: monthly_account_snapshots
#
#  id                                     :bigint           not null, primary key
#  avg_daily_balance_enabled              :boolean          default(FALSE)
#  avg_daily_balance_enabled_at           :datetime
#  avg_daily_balance_in_cents             :integer
#  avg_daily_balance_in_cents_recorded_at :datetime
#  dd_payroll                             :boolean
#  dd_payroll_set_at                      :datetime
#  ending_available_balance_in_cents      :integer
#  ending_current_balance_in_cents        :integer
#  ending_recorded_at                     :datetime
#  interest_amount_in_cents               :integer          default(0), not null
#  interest_payment_errors                :string
#  interest_payment_status                :string
#  interest_processed_at                  :datetime
#  interest_rate                          :decimal(5, 5)    default(0.0), not null
#  is_vip                                 :boolean          default(FALSE)
#  month                                  :integer          not null
#  range_start                            :date
#  starting_available_balance_in_cents    :integer
#  starting_current_balance_in_cents      :integer
#  starting_recorded_at                   :datetime
#  year                                   :integer          not null
#  created_at                             :datetime         not null
#  updated_at                             :datetime         not null
#  account_id                             :integer          not null
#  internal_adjustment_id                 :integer
#
# Indexes
#
#  month_snap_uniqueness  (month,year,account_id) UNIQUE
#
class MonthlyAccountSnapshot < ApplicationRecord
  include ApplicationHelper

  COMPLETED_INTEREST_STATUS = 'sent'
  ERRORED_INTEREST_STATUS = 'error'

  belongs_to :account
  belongs_to :internal_adjustment, optional: true

  before_save :zero_interest_if_interest_disabled
  before_create :set_range_start

  def self.sync_future_vip_interest_rates
    [Time.current.to_date, 1.month.from_now.to_date].map do |d|
      MonthlyAccountSnapshot.where(
        month: d.month, year: d.year, is_vip: true
      ).where.not(
        account_id: Account.where(interest_eligible: false).pluck(:id)
      ).update_all(
        interest_rate: Account::DD_TIER_INTEREST_RATE, updated_at: Time.current
      )
    end
  end

  def zero_interest_if_interest_disabled
    return if account.interest_eligible

    self.interest_amount_in_cents = 0
    self.interest_rate = 0
  end

  def earns_vip_interest?
    interest_rate > Account::DEFAULT_INTEREST_RATE
  end

  def set_range_start
    self.range_start = Date.parse("#{year}-#{month}-01")
  end

  def interest_subcode
    return InternalAdjustment::VIP_SUBCODE if dd_payroll

    InternalAdjustment::STD_SUBCODE
  end

  def interest_as_apy
    format('%.2f',
           (convert_apr_to_apy(interest_rate) * 100))
  end
end
