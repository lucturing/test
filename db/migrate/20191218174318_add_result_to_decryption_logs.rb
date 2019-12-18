class AddResultToDecryptionLogs < ActiveRecord::Migration[6.0]
  def change
    add_column :decryption_logs, :result, :string
    add_index :decryption_logs, :result
  end
end
