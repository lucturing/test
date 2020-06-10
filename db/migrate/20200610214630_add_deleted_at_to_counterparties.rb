class AddDeletedAtToCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties, :deleted_at, :datetime
    add_column :counterparties, :deleted_by_id, :integer
    add_index :counterparties, :deleted_at
  end
end
