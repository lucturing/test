class AddTransactionIdToGalileoApiLogs < ActiveRecord::Migration[6.0]
  def change
    add_column :galileo_api_logs, :transaction_id, :uuid, default: -> { "uuid_generate_v4()" }, null: false
  end
end
