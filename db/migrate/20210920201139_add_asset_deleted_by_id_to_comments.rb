class AddAssetDeletedByIdToComments < ActiveRecord::Migration[6.1]
  def change
    add_column :comments, :asset_deleted_by_id, :integer
    add_column :comments, :asset_deleted_at, :datetime
  end
end
