class RedoCertainChanges < ActiveRecord::Migration[6.1]
  def change
    change_column :check_deposits, :account_id, :integer, null: false
    change_column :bill_infos, :account_id, :integer, null: false
  end
end
