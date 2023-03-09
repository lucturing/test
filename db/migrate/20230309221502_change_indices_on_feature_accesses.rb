class ChangeIndicesOnFeatureAccesses < ActiveRecord::Migration[6.1]
  def change
    remove_index :feature_accesses, [:owner_id, :feature_id]
    add_index :feature_accesses, [:owner_id, :owner_type, :feature_id], unique: true, name: "feature-access-uniq"
  end
end
