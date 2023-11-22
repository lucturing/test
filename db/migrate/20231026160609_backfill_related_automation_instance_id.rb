class BackfillRelatedAutomationInstanceId < ActiveRecord::Migration[7.0]
  def change
    AutomationInstance.where.not(tran_id: nil).map do |i|
      i.tran.update(related_automation_instance_id: i.id)
    end
  end
end
