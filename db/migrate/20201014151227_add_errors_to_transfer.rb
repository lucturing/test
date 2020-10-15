class AddErrorsToTransfer < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :error_message, :string
  end
end
