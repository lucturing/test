class AddDeletedFieldsToExternalAccount < ActiveRecord::Migration[6.0]
  def change
    add_column :external_accounts, :deleted_at, :datetime
    add_column :external_accounts, :deleted_by_id, :integer
    add_index :external_accounts, :deleted_at
  end
end
