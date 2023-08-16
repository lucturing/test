class RenamePaycheckDataModels < ActiveRecord::Migration[7.0]
  def change
    rename_column :paycheck_rules, :paycheck_id, :automation_id
    rename_column :paycheck_rules, :paycheck_cycle, :automation_cycle
    rename_column :payday_instances, :paycheck_id, :automation_id
    rename_column :payday_instances, :paycheck_rule_id, :automation_rule_id

    rename_table :paychecks, :automations
    rename_table :payday_instances, :automation_instances
    rename_table :paycheck_rules, :automation_rules
  end
end
