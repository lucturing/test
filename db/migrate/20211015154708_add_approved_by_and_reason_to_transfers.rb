class AddApprovedByAndReasonToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :approved_by_id, :integer
    add_column :transfers, :wire_approval_reason, :text
  end
end
