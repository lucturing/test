class MakeIdempotencyRequired < ActiveRecord::Migration[6.1]
  def change
    change_column :transfers, :idempotency_key, :string, null: false
    add_index :transfers, :idempotency_key, unique: true
  end
end
