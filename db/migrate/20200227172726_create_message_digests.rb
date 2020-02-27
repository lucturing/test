class CreateMessageDigests < ActiveRecord::Migration[6.0]
  def change
    create_table :message_digests do |t|
      t.integer :user_id, null: false
      t.text :comment_ids, array: true, null: false, default: []
      t.datetime :deliver_after, null: false
      t.datetime :delivered_at

      t.timestamps
    end

    add_index :message_digests, :user_id
    add_index :message_digests, [:deliver_after, :delivered_at]
  end
end
