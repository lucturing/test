class UpdateScaleOfTrans < ActiveRecord::Migration[6.0]
  def change
    remove_column :trans, :settle_amount
    remove_column :trans, :billing_amount
    add_column :trans, :settle_amount_in_cents, :integer
    add_column :trans, :billing_amount_in_cents, :integer
  end
end
