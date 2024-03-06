class RemoveNullChecksOnCounterparties < ActiveRecord::Migration[7.0]
  def change
    change_column :counterparties, :astra_address_verified, :boolean, null: true, default: false
    change_column :counterparties, :astra_pull_enabled, :boolean, null: true, default: false
    change_column :counterparties, :astra_push_enabled, :boolean, null: true, default: false
    change_column :counterparties, :astra_removed, :boolean, null: true, default: false
  end
end
