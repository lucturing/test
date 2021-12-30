class AddOriginalUrlToStatements < ActiveRecord::Migration[6.1]
  def change
    add_column :statements, :original_url, :string
  end
end
