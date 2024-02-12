class AddErrorMessageToAutomationInstance < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_instances, :error_message, :string
  end
end
