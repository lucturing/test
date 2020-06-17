class AddLinkedToCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties, :linked, :boolean, null: false, default: true
    add_index :counterparties, :linked
  end
end
