class UpdateDefaultInterestRate < ActiveRecord::Migration[6.1]
  def change
    change_column :accounts, :default_interest_rate, :decimal, null: false, default: 0.002, precision: 5, scale: 5
  end
end
