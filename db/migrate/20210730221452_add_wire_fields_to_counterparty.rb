class AddWireFieldsToCounterparty < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :bank_name, :string
    add_column :counterparties, :bank_street_line_1, :string
    add_column :counterparties, :bank_street_line_2, :string
    add_column :counterparties, :bank_city, :string
    add_column :counterparties, :bank_state, :string
    add_column :counterparties, :bank_postal_code, :string
  end
end
