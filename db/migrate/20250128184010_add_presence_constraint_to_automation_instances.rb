class AddPresenceConstraintToAutomationInstances < ActiveRecord::Migration[7.0]
  def change
    change_column_null :automation_instances, :process_on, false
  end
end
