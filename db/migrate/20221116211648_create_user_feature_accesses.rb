class CreateUserFeatureAccesses < ActiveRecord::Migration[6.1]
  def change
    create_table :user_feature_accesses do |t|
      t.references :user, null: false, foreign_key: true
      t.references :user_feature, null: false, foreign_key: true
      t.datetime :activated_at
      t.references :admin

      t.timestamps
    end
    
    add_index :user_feature_accesses, [:user_id, :user_feature_id], unique: true
  end
end
