class AddProviderToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :provider, :string
    add_index :transfers, :provider
  end
end
