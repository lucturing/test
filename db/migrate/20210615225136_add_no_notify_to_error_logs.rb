class AddNoNotifyToErrorLogs < ActiveRecord::Migration[6.1]
  def change
    add_column :error_logs, :no_notify, :boolean, default: false
  end
end
