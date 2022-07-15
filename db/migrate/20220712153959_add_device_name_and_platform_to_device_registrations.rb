class AddDeviceNameAndPlatformToDeviceRegistrations < ActiveRecord::Migration[6.1]
  def change
    add_column :device_registrations, :device_name, :string
    add_column :device_registrations, :platform, :string
  end
end
