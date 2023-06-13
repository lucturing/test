class ReleaseReqsOnDisbursements < ActiveRecord::Migration[7.0]
  def change
    change_column :paycheck_rules, :deprecated_disbursements, :jsonb, null: true, default: []
    change_column :payday_instances, :deprecated_disbursements, :jsonb, null: true, default: []
  end
end
