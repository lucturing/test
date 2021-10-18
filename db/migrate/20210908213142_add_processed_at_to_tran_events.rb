class AddProcessedAtToTranEvents < ActiveRecord::Migration[6.1]
  def change
    add_column :tran_events, :processed_at, :datetime
  end
end
