class AddMoreAssociationFieldsToBillSuggestions < ActiveRecord::Migration[6.1]
  def change
    add_column :recurring_item_streams, :promoted_at, :datetime
    add_column :recurring_item_streams, :archived_at, :datetime
    add_column :recurring_item_streams, :bill_id, :integer
    add_index :recurring_item_streams, :promoted_at
    add_index :recurring_item_streams, :archived_at
  end
end
