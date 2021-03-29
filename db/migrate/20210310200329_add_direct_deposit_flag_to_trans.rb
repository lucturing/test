class AddDirectDepositFlagToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :direct_deposit, :boolean, null: false, default: false
    add_index :trans, :direct_deposit
  end
end
