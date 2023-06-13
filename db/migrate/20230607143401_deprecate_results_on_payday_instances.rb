class DeprecateResultsOnPaydayInstances < ActiveRecord::Migration[7.0]
  def change
    rename_column :payday_instances, :results, :deprecated_results
  end
end
