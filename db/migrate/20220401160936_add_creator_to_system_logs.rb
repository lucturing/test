class AddCreatorToSystemLogs < ActiveRecord::Migration[6.1]
  def change
    add_column :system_logs, :creator_id, :integer
    add_column :system_logs, :creator_type, :string

    add_index :system_logs, %i[creator_id creator_type]
  end
end
