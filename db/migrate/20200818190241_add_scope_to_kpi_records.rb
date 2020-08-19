class AddScopeToKpiRecords < ActiveRecord::Migration[6.0]
  def change
    add_column :kpi_records, :scope, :string
    add_index :kpi_records, :scope
    remove_index :kpi_records, %i[range_type range_start]
    add_index :kpi_records, %i[range_start scope range_type], unique: true
  end
end
