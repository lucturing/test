class AddExternalIdToInternalAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :internal_accounts, :external_id, :string
    add_index :internal_accounts, :external_id, unique: true
  end
end
