class AddSardineStatusFieldToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :sardine_status, :string
  end
end
