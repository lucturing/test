class AddAutopayEnabledAtToBills < ActiveRecord::Migration[6.0]
  def change
    add_column :bills, :autopay_enabled_at, :datetime
    add_index :bills, :autopay_enabled_at
  end
end
