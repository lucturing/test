class RenameForeignKeysForRecurring < ActiveRecord::Migration[6.0]
  def change
    rename_column :transfers, :scheduled_transfer_id, :recurring_transfer_id
  end
end
