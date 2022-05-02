class AddRetryOnCancelToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :retry_on_cancel, :boolean, null: false, default: false
  end
end
