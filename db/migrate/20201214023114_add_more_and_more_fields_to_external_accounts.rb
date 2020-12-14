class AddMoreAndMoreFieldsToExternalAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :external_accounts, :limit_in_cents, :integer
    add_column :external_accounts, :official_name, :string
  end
end
