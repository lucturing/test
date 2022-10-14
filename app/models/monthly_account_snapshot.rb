# == Schema Information
#
# Table name: monthly_account_snapshots
#
#  id                                  :bigint           not null, primary key
#  dd_payroll                          :boolean
#  dd_payroll_set_at                   :datetime
#  ending_available_balance_in_cents   :integer
#  ending_current_balance_in_cents     :integer
#  ending_recorded_at                  :datetime
#  interest_amount_in_cents            :integer          default(0), not null
#  interest_rate                       :decimal(5, 5)    default(0.0039), not null
#  month                               :integer          not null
#  range_start                         :date
#  starting_available_balance_in_cents :integer
#  starting_current_balance_in_cents   :integer
#  starting_recorded_at                :datetime
#  year                                :integer          not null
#  created_at                          :datetime         not null
#  updated_at                          :datetime         not null
#  account_id                          :integer          not null
#
# Indexes
#
#  month_snap_uniqueness  (month,year,account_id) UNIQUE
#
class MonthlyAccountSnapshot < ApplicationRecord
  belongs_to :account

  before_save :zero_interest_if_interest_disabled
  before_create :set_range_start

  def zero_interest_if_interest_disabled
    return if account.interest_eligible
    self.interest_amount_in_cents = 0
    self.interest_rate = 0
  end

  def set_range_start
    self.range_start = Date.parse("#{year}-#{month}-01")
  end
end
