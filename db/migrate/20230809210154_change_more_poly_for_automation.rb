class ChangeMorePolyForAutomation < ActiveRecord::Migration[7.0]
  def change
    AutomationDisbursement.where(source_type: 'PaycheckRule').update_all(source_type: 'AutomationRule')
  end
end
