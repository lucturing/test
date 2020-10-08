class CreateErrorLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :error_logs do |t|
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.text :message, null: false
      t.string :location
      t.datetime :reviewed_at

      t.timestamps
    end

    add_index :error_logs, %i[source_id source_type]
    add_index :error_logs, :reviewed_at
  end
end
