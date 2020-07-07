class CreateAnalyticsEvents < ActiveRecord::Migration[6.0]
  def change
    create_table :analytics_events do |t|
      t.string :name, null: false
      t.jsonb :data, null: false, default: {}
      t.datetime :processed_at
      t.string :source
      t.string :target, null: false, default: 'system'
      t.integer :reportable_identity_id, null: false
      t.string :ip_address

      t.timestamps
    end

    add_index :analytics_events, :reportable_identity_id
  end
end
