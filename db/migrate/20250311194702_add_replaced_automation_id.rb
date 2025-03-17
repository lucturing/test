class AddReplacedAutomationId < ActiveRecord::Migration[7.0]
  def change
    add_column :automations, :replaced_automation_id, :integer, null: true
    add_index :automations, :replaced_automation_id
  end
end
