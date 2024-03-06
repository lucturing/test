class AddCardFieldsToCounterparties < ActiveRecord::Migration[7.0]
  def change
    add_column :counterparties, :astra_id, :string
    add_column :counterparties, :astra_push_enabled, :boolean, null: false, default: false
    add_column :counterparties, :astra_pull_enabled, :boolean, null: false, default: false
    add_column :counterparties, :astra_status, :string
    add_column :counterparties, :expiration_date, :date
    add_column :counterparties, :astra_address_verified, :boolean, null: false, default: false
    add_column :counterparties, :astra_interchange_category, :string
    add_column :counterparties, :astra_removed, :boolean, null: false, default: false
    add_index :counterparties, :astra_id, unique: true
    add_index :counterparties, :astra_status 
  end
end
