class AddRelatedAutomationInstanceIdToTrans < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :related_automation_instance_id, :integer
  end
end
