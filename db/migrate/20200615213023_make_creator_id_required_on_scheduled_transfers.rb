class MakeCreatorIdRequiredOnScheduledTransfers < ActiveRecord::Migration[6.0]
  def change
    change_column :scheduled_transfers, :creator_id, :integer, null: false
    add_index :scheduled_transfers, :creator_id
  end
end
