class AddFirstBlankAtToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :first_debited_at, :datetime
    add_index :accounts, :first_debited_at
  end
end
