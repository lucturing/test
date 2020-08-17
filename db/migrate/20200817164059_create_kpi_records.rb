class CreateKpiRecords < ActiveRecord::Migration[6.0]
  def change
    create_table :kpi_records do |t|
      t.string :range_type, null: false
      t.date :start_date, null: false
      t.jsonb :data, null: false, default: {}

      t.timestamps
    end

    add_index :kpi_records, %i[range_type start_date]
  end
end
