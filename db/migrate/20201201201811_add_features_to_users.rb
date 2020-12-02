class AddFeaturesToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :features, :text, array: true, default: []
    add_index :users, :features, using: :gin
  end
end
