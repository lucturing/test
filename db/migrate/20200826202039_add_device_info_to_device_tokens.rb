class AddDeviceInfoToDeviceTokens < ActiveRecord::Migration[6.0]
  def change
    add_column :device_tokens, :platform, :string
    add_column :device_tokens, :name, :string
  end
end
