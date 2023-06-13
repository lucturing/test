class BackfillDisbursementResults < ActiveRecord::Migration[7.0]
  def change
    PaydayInstance.where.not(processed_at: nil).map do |pi|
      next unless pi.results.is_a?(Array)
      pi.results.map do |d|
        pi.automation_disbursements.find_by(target_type: d['to_type'], target_id: d['to_id']).update(transfer_id: d['transfer_id'], error_message: d['error_message'])
      end
    end
  end
end