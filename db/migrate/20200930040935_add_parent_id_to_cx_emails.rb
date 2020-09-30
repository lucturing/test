class AddParentIdToCxEmails < ActiveRecord::Migration[6.0]
  def change
    add_column :cx_emails, :root_email_id, :integer
    add_index :cx_emails, :root_email_id
  end
end
