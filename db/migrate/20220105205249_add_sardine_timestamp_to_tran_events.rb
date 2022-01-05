class AddSardineTimestampToTranEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :tran_events, :sardine_synced_at, :datetime
  end
end
