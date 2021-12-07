class AddCheckIdToTransfer < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :check_number, :string
  end
end
