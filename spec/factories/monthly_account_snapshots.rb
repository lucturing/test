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
FactoryBot.define do
  factory :monthly_account_snapshot do
    month { 1 }
    year { 1 }
    account_id { 1 }
    starting_available_balance_in_cents { 1 }
    starting_current_balance_in_cents { 1 }
    ending_available_balance_in_cents { 1 }
    ending_current_balance_in_cents { 1 }
  end
end
