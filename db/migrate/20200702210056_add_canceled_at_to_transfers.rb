class AddCanceledAtToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :canceled_at, :datetime
    add_column :transfers, :canceled_by_user, :boolean, default: false
    add_index :transfers, :canceled_at
  end
end
