class CreateEmailLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :email_logs do |t|
      t.integer :user_id
      t.string :email
      t.string :mailer_class
      t.string :mailer

      t.timestamps
    end
    add_index :email_logs, :user_id
  end
end
