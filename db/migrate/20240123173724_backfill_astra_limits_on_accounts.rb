class BackfillAstraLimitsOnAccounts < ActiveRecord::Migration[7.0]
  def change
    Account.open.pluck(:id).map do |account_id|
      Limits::BackfillLimitJob.perform_later(
        obj_id: account_id,
        obj_class: Account.name,
        limit_type: LimitRestriction::ASTRA_ACH_CREDIT_KEY
      )
      Limits::BackfillLimitJob.perform_later(
        obj_id: account_id,
        obj_class: Account.name,
        limit_type: LimitRestriction::ASTRA_ACH_DEBIT_KEY
      )

    end
  end
end
