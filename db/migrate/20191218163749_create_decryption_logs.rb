class CreateDecryptionLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :decryption_logs do |t|
      t.integer :decrypter_id, null: false
      t.integer :source_id, null: false
      t.string :source_type, null: false
      t.string :field, null: false
      t.string :notes

      t.timestamps
    end

    add_index :decryption_logs, :decrypter_id
    add_index :decryption_logs, [:source_id, :source_type]
    add_index :decryption_logs, :field
  end
end
