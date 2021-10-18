class AddStatusFlagsToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :plaid_status, :string
    add_column :counterparties, :plaid_data_first_load_at, :datetime
  end
end
