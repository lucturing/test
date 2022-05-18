class AddIndexesToGoals < ActiveRecord::Migration[6.1]
  def change
    add_index :subaccounts, :soft_archived_at
    add_index :subaccounts, :archived_at
  end
end
