class AddNameToStatements < ActiveRecord::Migration[6.1]
  def change
    add_column :statements, :name, :string
  end
end
