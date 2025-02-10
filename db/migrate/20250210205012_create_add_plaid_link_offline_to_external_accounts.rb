class CreateAddPlaidLinkOfflineToExternalAccounts < ActiveRecord::Migration[7.0]
  def change
    create_table :add_plaid_link_offline_to_external_accounts do |t|
      t.boolean :plaid_link_offline

      t.timestamps
    end
  end
end
