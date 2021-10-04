class AddLimitTypeToRecurringTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :recurring_transfers, :limit_type, :string
  end
end
