class AddForexExemptToAccounts < ActiveRecord::Migration[7.0]
  def change
    add_column :accounts, :forex_exempt, :boolean, null: false, default: false
  end
end
