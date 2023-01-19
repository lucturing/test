class RemoveAccountIdFromExternalAccounts < ActiveRecord::Migration[6.1]
  def change
    remove_column :external_accounts, :account_id
  end
end
