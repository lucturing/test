class AddCdnShorturlToAssets < ActiveRecord::Migration[6.1]
  def change
    add_column :assets, :cdn_short_url, :string
  end
end
