class CreateAdminLogs < ActiveRecord::Migration[6.0]
  def change
    create_table :admin_logs do |t|
      t.integer :admin_id
      t.string :browser
      t.string :ip_address
      t.string :controller
      t.string :action
      t.jsonb :params
      t.string :note

      t.timestamps
    end

    add_index :admin_logs, :admin_id
  end
end
