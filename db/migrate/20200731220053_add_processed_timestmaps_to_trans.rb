class AddProcessedTimestmapsToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :processed_data_at, :datetime
    add_column :trans, :processed_notifications_at, :datetime

    add_index :trans, :processed_data_at
    add_index :trans, :processed_notifications_at
  end
end
