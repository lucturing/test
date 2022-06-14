class AddBlacklickedAtAndEncryptedAccountNumsToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :blacklisted_at, :datetime
    add_column :counterparties, :encrypted_account_number, :string
    add_column :counterparties, :encrypted_routing_number, :string

    add_index :counterparties, :blacklisted_at
    add_index :counterparties, :encrypted_account_number
    add_index :counterparties, :encrypted_routing_number
  end
end
