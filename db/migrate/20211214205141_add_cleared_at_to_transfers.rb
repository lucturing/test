class AddClearedAtToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :cleared_at, :datetime
  end
end
