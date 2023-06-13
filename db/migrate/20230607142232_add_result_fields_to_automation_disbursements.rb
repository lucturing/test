class AddResultFieldsToAutomationDisbursements < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_disbursements, :transfer_id, :integer
    add_index :automation_disbursements, :transfer_id
    add_column :automation_disbursements, :error_message, :string
  end
end
