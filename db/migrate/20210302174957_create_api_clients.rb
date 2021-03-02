class CreateApiClients < ActiveRecord::Migration[6.0]
  def change
    create_table :api_clients do |t|
      t.string :name, null: false
      t.string :client_id, null: false
      t.string :client_secret, null: false

      t.timestamps
    end

    add_index :api_clients, :client_id, unique: true
    add_index :api_clients, :client_secret, unique: true
    add_index :api_clients, %i[client_id client_secret]
  end
end
