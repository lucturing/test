class AddProcessingInitiatedAtToInternalAdjustments < ActiveRecord::Migration[6.1]
  def change
    add_column :internal_adjustments, :processing_initiated_at, :datetime
    add_column :internal_adjustments, :processing_completed_at, :datetime
  end
end
