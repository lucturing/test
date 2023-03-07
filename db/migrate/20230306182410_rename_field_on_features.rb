class RenameFieldOnFeatures < ActiveRecord::Migration[6.1]
  def change
    rename_column :feature_accesses, :user_feature_id, :feature_id
  end
end
