class AddFieldsToTransfer < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :effective_date, :date
  end
end
