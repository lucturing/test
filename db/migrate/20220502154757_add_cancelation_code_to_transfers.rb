class AddCancelationCodeToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :cancelation_code, :string
  end
end
