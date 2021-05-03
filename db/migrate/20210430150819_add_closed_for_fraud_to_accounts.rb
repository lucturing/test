class AddClosedForFraudToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts,
               :closed_for_fraud,
               :boolean,
               null: false, default: false
    add_index :accounts, :closed_for_fraud
  end
end
