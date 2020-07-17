class AddTpErrorToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :tp_error, :string
  end
end
