class AddAssetInfoToComment < ActiveRecord::Migration[6.1]
  def change
    add_column :comments, :asset_url, :string
    add_column :comments, :asset_type, :string
    add_column :comments, :format, :string, null: false, default: 'text'
  end
end
