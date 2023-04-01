class UpdateDefaultInterestApril < ActiveRecord::Migration[6.1]
  def change
    std_rate = 0.0060
    vip_rate = 0.0243

    change_column :accounts, :default_interest_rate, :decimal, null: false, default: std_rate, precision: 5, scale: 5
    change_column :monthly_account_snapshots, :interest_rate, :decimal, null: false, default: std_rate, precision: 5, scale: 5
    Account.fbo.open.interest_eligible.update_all(default_interest_rate: std_rate) # 0.60%

    ineligible_ids = Account.where(interest_eligible: false).pluck(:id)

    [[4,2023],[5,2023]].map do |set|
      # Standard Interest
      MonthlyAccountSnapshot.where(
        month: set[0], year: set[1], dd_payroll: [nil,false]
      ).where.not(account_id: ineligible_ids).update_all(interest_rate: std_rate)

      # VIP interest
      MonthlyAccountSnapshot.where(
        month: set[0], year: set[1], dd_payroll: true
      ).where.not(account_id: ineligible_ids).update_all(interest_rate: vip_rate)
    end
  end
end
