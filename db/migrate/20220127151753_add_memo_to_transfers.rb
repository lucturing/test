class AddMemoToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :memo, :string
  end
end
