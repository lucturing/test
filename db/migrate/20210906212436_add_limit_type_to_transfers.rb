class AddLimitTypeToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :limit_type, :string
    add_index :transfers, :limit_type
  end
end
