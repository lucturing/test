class AddClearanceProcessedAtToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :clearance_processed_at, :datetime
  end
end
