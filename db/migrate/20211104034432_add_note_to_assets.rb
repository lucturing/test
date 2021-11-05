class AddNoteToAssets < ActiveRecord::Migration[6.1]
  def change
    add_column :assets, :note, :string
  end
end
