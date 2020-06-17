class AddNameToCounterparty < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties, :name, :string
  end
end
