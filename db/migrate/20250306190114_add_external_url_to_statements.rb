class AddExternalUrlToStatements < ActiveRecord::Migration[7.0]
  def change
    add_column :statements, :external_url, :string
  end
end
