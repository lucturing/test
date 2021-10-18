class AddVirtualCardsIssuedAtToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :virtual_cards_issued_at, :datetime
  end
end
