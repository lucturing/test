class BackfillAutomationDisbursementPolys < ActiveRecord::Migration[7.0]
  def change
    AutomationDisbursement.where(source_type: 'PaydayInstance').update_all(source_type: 'AutomationInstance')
  end
end
