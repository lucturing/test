class CreateStatusChangeLogs < ActiveRecord::Migration[6.1]
  def change
    create_table :status_change_logs do |t|
      t.string :current_status, null: false
      t.string :previous_status, null: false
      t.integer :conversation_id, null: false
      t.integer :previous_status_duration, null: false

      t.timestamps
    end

    add_index :status_change_logs, :previous_status
  end
end
