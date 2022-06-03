class AddSavingModeToBill < ActiveRecord::Migration[6.1]
  def change
    add_column :bills, :reserve_mode, :string, null: false, default: 'smart'
  end
end
