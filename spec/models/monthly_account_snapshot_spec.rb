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
require 'rails_helper'

RSpec.describe MonthlyAccountSnapshot, type: :model do
  let(:account) { create(:account) }
  let(:subject) do
    create(
      :monthly_account_snapshot,
      account: account,
      month: Date.today.month,
      year: Date.today.year
    )
  end

  describe '#zero_interest_if_interest_disabled' do
    it 'doesnt zero out if the account is interest eligible' do
      expect(subject.update(interest_rate: 0.100)).to eq true
      expect(subject.interest_rate).to eq 0.100
    end

    it 'zeroes out interest if account is interest ineligible' do
      account.update(interest_eligible: false)
      expect(subject.update(interest_rate: 0.100)).to eq true
      expect(subject.interest_rate).to eq 0
    end
  end
end
