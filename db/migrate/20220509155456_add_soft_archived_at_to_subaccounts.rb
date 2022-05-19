class AddSoftArchivedAtToSubaccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :subaccounts, :soft_archived_at, :datetime, default: nil
  end
end
