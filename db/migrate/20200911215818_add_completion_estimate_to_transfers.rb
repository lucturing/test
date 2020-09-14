class AddCompletionEstimateToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :completion_estimate, :datetime
  end
end
