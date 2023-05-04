class BackfillAutomationAchLimits < ActiveRecord::Migration[6.1]
  def change
    Account.open.pluck(:id).map do |id|
      Limits::BackfillLimitJob.perform_later(
        obj_id: id, 
        obj_class: 'Account', 
        limit_type: LimitRestriction::AUTOMATION_ACH_CREDIT_KEY
      )
    end
  end
end
