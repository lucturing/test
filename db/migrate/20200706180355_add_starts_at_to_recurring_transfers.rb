class AddStartsAtToRecurringTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :recurring_transfers, :starts_at, :datetime, null: false
  end
end
