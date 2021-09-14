class RenameAssetInfoToComment < ActiveRecord::Migration[6.1]
  def change
    rename_column :comments, :asset_url, :asset_key
  end
end
