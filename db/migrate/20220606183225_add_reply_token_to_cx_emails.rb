class AddReplyTokenToCxEmails < ActiveRecord::Migration[6.1]
  def change
    add_column :cx_emails, :reply_token, :string
  end
end
