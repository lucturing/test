class MoveUserFeaturesToFeatures < ActiveRecord::Migration[6.1]
  def change
    rename_table :user_features, :features
    rename_table :user_feature_accesses, :feature_accesses
    add_column :features, :type, :string, null: false, default: 'UserFeature'
    rename_column :feature_accesses, :user_id, :owner_id
    add_column :feature_accesses, :owner_type, :string, null: false, default: 'User'
    add_index :feature_accesses, [:owner_id, :owner_type]
  end
end
