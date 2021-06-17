class AddAccountIdToGoals < ActiveRecord::Migration[6.1]
  def change
    add_column :goals, :account_id, :integer
    add_index :goals, :account_id
  end
end
