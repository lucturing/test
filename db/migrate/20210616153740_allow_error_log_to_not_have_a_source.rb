class AllowErrorLogToNotHaveASource < ActiveRecord::Migration[6.1]
  def change
    change_column :error_logs, :source_id, :integer, null: true
    change_column :error_logs, :source_type, :string, null: true
  end
end
