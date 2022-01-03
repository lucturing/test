class AddActiveToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :active, :boolean, null: false, default: true
    add_index :banks, :active
  end
end
