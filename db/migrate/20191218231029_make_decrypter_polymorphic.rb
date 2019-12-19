class MakeDecrypterPolymorphic < ActiveRecord::Migration[6.0]
  def change
    DecryptionLog.delete_all
    add_column :decryption_logs, :decrypter_type, :string, null: false
    remove_index :decryption_logs, :decrypter_id
    add_index :decryption_logs, [:decrypter_type, :decrypter_id]
  end
end
