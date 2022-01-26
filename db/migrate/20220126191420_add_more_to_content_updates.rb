class AddMoreToContentUpdates < ActiveRecord::Migration[6.1]
  def change
    add_column :content_updates, :cta_text, :string
    add_column :content_updates, :cta_location, :string
  end
end
