class AddEscalationTypeToErrorLogs < ActiveRecord::Migration[6.1]
  def change
    add_column :error_logs, :escalation, :string, null: false, default: 'none'
  end
end
