class CreateSystemLogs < ActiveRecord::Migration[6.1]
  def change
    create_table :system_logs do |t|
      t.string :event, null: false
      t.integer :object_id, limit: 8
      t.string :object_type
      t.string :message
      t.jsonb :data, null: false, default: {}
      t.string :context, null: false, default: 'info'

      t.timestamps
    end

    add_index :system_logs, :event
    add_index :system_logs, [:object_id, :object_type]
  end
end
