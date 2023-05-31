class AddCodeToExternalApiLogs < ActiveRecord::Migration[7.0]
  def change
    add_column :external_api_logs, :code, :string
  end
end
