class MakeAppIdempotencyUniq < ActiveRecord::Migration[6.0]
  def change
    change_column :account_applications, :idempotency_key, :string, null: false
    add_index :account_applications, :idempotency_key, unique: true
  end
end
