class RemoveIndexOnDeprecatedFeatures < ActiveRecord::Migration[6.1]
  def change
    remove_index :users, :deprecated_features
  end
end
