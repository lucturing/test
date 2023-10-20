class AddFulfillmentStatusAndRealizedAmountToAutoDisbursements < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_disbursements, :fulfillment_status, :string, default: 'pending', if_not_exists: true
    add_column :automation_disbursements, :realized_amount_in_cents, :integer, if_not_exists: true
  end
end
