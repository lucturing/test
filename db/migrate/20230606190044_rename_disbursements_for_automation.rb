class RenameDisbursementsForAutomation < ActiveRecord::Migration[7.0]
  def change
    rename_column :payday_instances, :disbursements, :deprecated_disbursements
    rename_column :paycheck_rules, :disbursements, :deprecated_disbursements
  end
end
