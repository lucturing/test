class CreateCommentReadReceipts < ActiveRecord::Migration[6.0]
  def change
    create_table :comment_read_receipts do |t|
      t.integer :comment_id, null: false
      t.integer :user_id, null: false
      t.datetime :read_at, null: false

      t.timestamps
    end
    add_index :comment_read_receipts, :comment_id
    add_index :comment_read_receipts, :user_id
  end
end
