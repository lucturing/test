class AddCardsIssuedAtToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :cards_issued_at, :datetime
    add_index :accounts, :cards_issued_at
  end
end
