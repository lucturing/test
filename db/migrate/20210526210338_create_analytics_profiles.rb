class CreateAnalyticsProfiles < ActiveRecord::Migration[6.1]
  def change
    create_table :analytics_profiles do |t|
      t.string :external_id, null: false
      t.integer :user_id, null: false
      t.datetime :last_synced_at
      t.string :sync_target, null: false

      t.timestamps
    end

    add_index :analytics_profiles, :external_id, unique: true
    add_index :analytics_profiles, :user_id
    add_index :analytics_profiles, %i[user_id sync_target], unique: true
  end
end
