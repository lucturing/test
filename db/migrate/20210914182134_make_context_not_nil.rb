class MakeContextNotNil < ActiveRecord::Migration[6.1]
  def change
    change_column :cx_emails, :context, :string, null: true
  end
end
