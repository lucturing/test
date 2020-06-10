class RenameGalileoLogs < ActiveRecord::Migration[6.0]
  def change
    rename_table :galileo_api_logs, :external_api_logs
    add_column :external_api_logs, :service, :string
  end
end
