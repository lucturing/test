class AddKeysetToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :keyset, :string
    Counterparty.where.not(plaid_access_token: nil).update_all(keyset: 'radius')
  end
end
