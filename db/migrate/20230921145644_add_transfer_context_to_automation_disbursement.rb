class AddTransferContextToAutomationDisbursement < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_disbursements, :transfer_context, :string, null: false, default: 'transfer'
  end
end
