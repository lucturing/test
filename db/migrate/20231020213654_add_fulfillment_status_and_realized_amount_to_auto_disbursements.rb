class AddFulfillmentStatusAndRealizedAmountToAutoDisbursements < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_disbursements, :fulfillment_status, :string, default: 'pending'
    add_column :automation_disbursements, :realized_amount_in_cents, :integer
  end
end
