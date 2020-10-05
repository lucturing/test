class AddArchivedToCxEmails < ActiveRecord::Migration[6.0]
  def change
    add_column :cx_emails, :archived_by_id, :integer
    add_column :cx_emails, :archived_at, :datetime
    add_index :cx_emails, :archived_at
  end
end
