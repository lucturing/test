class AddImageUrlToContentUpdate < ActiveRecord::Migration[6.0]
  def change
    add_column :content_updates, :image_url, :string
  end
end
