class AddContextToCxEmail < ActiveRecord::Migration[6.1]
  def change
    add_column :cx_emails, :context, :string
  end
end
