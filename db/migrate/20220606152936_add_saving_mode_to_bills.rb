class AddSavingModeToBills < ActiveRecord::Migration[6.1]
  def change
    add_column :bills, :reserve_mode, :string, null: false, default: 'smart'
    add_reference :subaccounts, :bill, index: :true
  end
end
