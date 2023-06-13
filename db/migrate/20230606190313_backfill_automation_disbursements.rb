class BackfillAutomationDisbursements < ActiveRecord::Migration[7.0]
  def change
    PaydayInstance.where.not(processed_at: nil).map do |pi|
      pi.deprecated_disbursements.map do |disb|
        target = disb['to_type'].constantize.find(disb['to_id'])
        pi.automation_disbursements.create(source: pi, target: target, amount_in_cents: disb['amount_in_cents'])
      end
    end

    PaycheckRule.all.map do |pr|
      pr.deprecated_disbursements.map do |disb|
        target = disb['to_type'].constantize.find(disb['to_id'])
        pr.automation_disbursements.create(source: pr, target: target, amount_in_cents: disb['amount_in_cents'])
      end
    end
  end
end
