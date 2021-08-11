class AddArchivedAtToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :archived_at, :datetime
    add_column :trans, :archived_reason, :string
    add_index :trans, :archived_at
  end
end
