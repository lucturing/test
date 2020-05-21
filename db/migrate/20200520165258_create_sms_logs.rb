class CreateSmsLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :sms_logs do |t|
      t.integer :recipient_id, null: false
      t.string :phone_number, null: false
      t.string :message, null: false

      t.timestamps
    end

    add_index :sms_logs, :recipient_id
  end
end
