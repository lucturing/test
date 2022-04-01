class AddContextIndexToSystemLogs < ActiveRecord::Migration[6.1]
  def change
    add_index :system_logs, :context
  end
end
