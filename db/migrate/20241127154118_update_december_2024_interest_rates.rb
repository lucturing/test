class UpdateDecember2024InterestRates < ActiveRecord::Migration[7.0]
  def change
    MonthlyAccountSnapshot.where(
      month: 12, year: 2024, is_vip: true
    ).where.not(
      account_id: Account.where(interest_eligible: false).pluck(:id)
    ).update_all(
      interest_rate: Account::DD_TIER_INTEREST_RATE, updated_at: Time.current
    )
    MonthlyAccountSnapshot.where(
      month: 1, year: 2025, is_vip: true
    ).where.not(
      account_id: Account.where(interest_eligible: false).pluck(:id)
    ).update_all(
      interest_rate: Account::DD_TIER_INTEREST_RATE, updated_at: Time.current
    )
  end
end
