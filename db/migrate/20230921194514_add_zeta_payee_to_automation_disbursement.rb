class AddZetaPayeeToAutomationDisbursement < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_disbursements, :zeta_payee_id, :integer
  end
end
