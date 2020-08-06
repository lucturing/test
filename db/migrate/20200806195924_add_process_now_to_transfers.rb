class AddProcessNowToTransfers < ActiveRecord::Migration[6.0]
  def change
    add_column :transfers, :process_now, :boolean, null: false, default: false
  end
end
