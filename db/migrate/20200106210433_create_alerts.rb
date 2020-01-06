class CreateAlerts < ActiveRecord::Migration[6.0]
  def change
    create_table :alerts do |t|
      t.integer :user_id, null: false
      t.string :title, null: false
      t.string :event, null: false
      t.integer :source_id
      t.string :source_type
      t.datetime :dismissed_at
      t.datetime :actioned_at
      t.datetime :expires_at
      t.datetime :expired_at
      t.jsonb :meta, null: false, default: {}

      t.timestamps
    end

    add_index :alerts, :user_id
    add_index :alerts, :event
    add_index :alerts, [:source_id, :source_type]
    add_index :alerts, :actioned_at
    add_index :alerts, :dismissed_at
    add_index :alerts, :expires_at
    add_index :alerts, :expired_at
  end
end
