class CreateCxEmails < ActiveRecord::Migration[6.0]
  def change
    create_table :cx_emails do |t|
      t.string :from, null: false
      t.string :to, null: false
      t.string :subject, null: false
      t.text :content, null: false
      t.datetime :delivered_at
      t.integer :status_code
      t.integer :sender_id
      t.string :sender_type
      t.string :direction, null: false
      t.integer :conversation_id

      t.timestamps
    end

    add_index :cx_emails, :from
    add_index :cx_emails, %i[sender_type sender_id]
    add_index :cx_emails, :conversation_id
  end
end
