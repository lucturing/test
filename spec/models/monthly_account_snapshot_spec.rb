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
#  interest_rate                       :decimal(5, 5)    default(0.002), not null
#  month                               :integer          not null
#  starting_available_balance_in_cents :integer
#  starting_current_balance_in_cents   :integer
#  starting_recorded_at                :datetime
#  tier                                :string
#  year                                :integer          not null
#  created_at                          :datetime         not null
#  updated_at                          :datetime         not null
#  account_id                          :integer          not null
#
# Indexes
#
#  month_snap_uniqueness  (month,year,account_id) UNIQUE
#
require 'rails_helper'

RSpec.describe MonthlyAccountSnapshot, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
