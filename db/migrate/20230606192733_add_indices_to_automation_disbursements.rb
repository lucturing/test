class AddIndicesToAutomationDisbursements < ActiveRecord::Migration[7.0]
  def change
    add_index :automation_disbursements, [:source_type, :source_id]
    add_index :automation_disbursements, [:target_type, :target_id]
    add_index :automation_disbursements, [:source_type, :source_id, :target_type, :target_id], unique: true, name: 'unique_automation_disbursements'
  end
end
