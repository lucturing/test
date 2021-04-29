class AddErrorMessageToPendingDisbursements < ActiveRecord::Migration[6.1]
  def change
    add_column :pending_disbursements, :error_message, :string
  end
end
