class AddDataToErrorLogs < ActiveRecord::Migration[6.0]
  def change
    add_column :error_logs, :data, :jsonb, null: false, default: {}
  end
end
