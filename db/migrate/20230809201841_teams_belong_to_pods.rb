class TeamsBelongToPods < ActiveRecord::Migration[7.0]
  def change
    add_column :teams, :household_id, :integer
    add_index :teams, :household_id
    rename_column :accounts, :pod_id, :deprecated_household_id
  end
end
