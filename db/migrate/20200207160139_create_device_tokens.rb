class CreateDeviceTokens < ActiveRecord::Migration[6.0]
  def change
    create_table :device_tokens do |t|
      t.integer :user_id
      t.string :token
      t.boolean :active
      t.string :env

      t.timestamps
    end
  end
end
