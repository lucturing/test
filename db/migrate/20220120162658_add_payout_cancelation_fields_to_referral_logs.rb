class AddPayoutCancelationFieldsToReferralLogs < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_logs, :payout_canceled_at, :datetime
    add_column :referral_logs, :payout_cancellation_reason, :string
  end
end
