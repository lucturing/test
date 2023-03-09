class AddFieldsToCounterpartiesForPlaid < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :plaid_historical_update_completed_at, :datetime
  end
end
