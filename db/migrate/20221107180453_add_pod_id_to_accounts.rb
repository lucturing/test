class AddPodIdToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :pod_id, :integer
    add_index :accounts, :pod_id
  end
end
