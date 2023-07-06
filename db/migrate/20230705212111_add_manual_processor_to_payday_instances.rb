class AddManualProcessorToPaydayInstances < ActiveRecord::Migration[7.0]
  def change
    add_column :payday_instances, :manual_processor_id, :integer
    add_column :payday_instances, :manual_processor_type, :string
  end
end
