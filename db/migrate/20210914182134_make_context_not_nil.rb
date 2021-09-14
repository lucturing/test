class MakeContextNotNil < ActiveRecord::Migration[6.1]
  def up
    change_column :cx_emails, 
                  :context, 
                  :string, 
                  null: false
  end

  def down
    change_column :cx_emails, 
                  :context, 
                  :string, 
                  null: true
  end
end
