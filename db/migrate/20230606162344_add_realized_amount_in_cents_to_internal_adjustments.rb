class AddRealizedAmountInCentsToInternalAdjustments < ActiveRecord::Migration[7.0]
  def change
    add_column :internal_adjustments, :realized_amount_in_cents, :integer, null: false, default: 0
  end
end
