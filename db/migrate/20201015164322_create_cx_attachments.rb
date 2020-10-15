class CreateCxAttachments < ActiveRecord::Migration[6.0]
  def change
    create_table :cx_attachments do |t|
      t.integer :cx_email_id, null: false
      t.integer :admin_id, null: false
      t.string :file_name, null: false

      t.timestamps
    end

    add_index :cx_attachments, :cx_email_id
    add_index :cx_attachments, :admin_id
  end
end
