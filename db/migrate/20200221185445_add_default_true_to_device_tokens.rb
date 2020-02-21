class AddDefaultTrueToDeviceTokens < ActiveRecord::Migration[6.0]
  def change
    change_column :device_tokens, :active, :boolean, default: true
  end
end
