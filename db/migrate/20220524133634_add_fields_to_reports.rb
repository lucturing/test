class AddFieldsToReports < ActiveRecord::Migration[6.1]
  def change
    add_column :reports, :start_date, :date
    add_column :reports, :end_date, :date
    add_column :reports, :params, :jsonb, null: false, default: {}
    add_index :reports, [:requester_type, :requester_id]
    add_index :reports, :name
  end
end
