class AddAssetIdToComments < ActiveRecord::Migration[6.1]
  def change
    add_column :comments, :asset_id, :integer
    add_index :comments, :asset_id
  end
end
