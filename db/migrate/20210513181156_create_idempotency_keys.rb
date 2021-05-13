class CreateIdempotencyKeys < ActiveRecord::Migration[6.1]
  def change
    create_table :idempotency_keys do |t|
      t.string :key, null: false
      t.string :location
      t.integer :user_id

      t.timestamps
    end

    add_index :idempotency_keys, :key, unique: true
    add_index :idempotency_keys, :user_id
  end
end
