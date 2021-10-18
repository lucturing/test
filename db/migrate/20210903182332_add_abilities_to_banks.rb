class AddAbilitiesToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :physical_cards, :boolean, default: false, null: false
    add_column :banks, :virtual_cards, :boolean, default: false, null: false
    add_column :banks, :wires, :boolean, default: false, null: false
    add_column :banks, :mrdc, :boolean, default: false, null: false
  end
end
