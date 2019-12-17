class CreateDevicePins < ActiveRecord::Migration[6.0]
  def change
    create_table :device_pins do |t|
      t.integer :code
      t.integer :pfm_user_id

      t.timestamps
    end

    add_index :device_pins, :code
    add_index :device_pins, :pfm_user_id
  end
end
