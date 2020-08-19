class CreateKpiRecords < ActiveRecord::Migration[6.0]
  def change
    create_table :kpi_records do |t|
      t.string :range_type, null: false
      t.datetime :range_start, null: false
      t.jsonb :data, null: false, default: {}

      t.timestamps
    end

    add_index :kpi_records, %i[range_type range_start]
  end
end
