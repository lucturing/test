class AddUniqueInstanceToPaydayInstance < ActiveRecord::Migration[7.0]
  def change
    add_index :payday_instances, [:paycheck_rule_id, :process_on], unique: true
  end
end
