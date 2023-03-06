class DeprecateFeaturesOnUser < ActiveRecord::Migration[6.1]
  def change
    rename_column :users, :features, :deprecated_features
  end
end
