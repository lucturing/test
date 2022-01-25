class AddPayoutSnapshotToReferralLogs < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_logs, :referrer_payout_in_cents, :integer
    add_column :referral_logs, :referred_payout_in_cents, :integer
    add_column :referral_logs, :actual_referrer_payout_in_cents, :integer
    add_column :referral_logs, :referrer_payout_cap_utilization, :integer
    add_column :referral_logs, :referred_payout_code, :string
    add_column :referral_logs, :referrer_payout_code, :string

    remove_column :referral_logs, :payout_canceled_at, :datetime # will use processed_at + referrer_payout_code 
    remove_column :referral_logs, :payout_cancellation_reason # will use referrer_payout_code
  end
end
