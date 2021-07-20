class CreateExternalKeys < ActiveRecord::Migration[6.1]
  def change
    create_table :external_keys do |t|
      t.string :scope, null: false
      t.string :client, null: false
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.string :token, null: false
      t.datetime :deactivated_at

      t.timestamps
    end

    add_index :external_keys, :token
    add_index :external_keys, [:client, :scope]
    add_index :external_keys, [:source_id, :source_type, :client, :scope], unique: true, name: 'ext_keys_source_and_scope'
    add_index :external_keys, :deactivated_at
  end
end
