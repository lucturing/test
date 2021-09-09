class AddIndexToBanks < ActiveRecord::Migration[6.1]
  def change
    rename_column :banks, :client_code, :bank_client
    add_index :banks, :bank_client, unique: true
  end
end
