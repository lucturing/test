class AddTransactionIdsToRefLogs < ActiveRecord::Migration[6.1]
  def change
    add_column :referral_logs, :referred_payout_transaction_id, :integer
    add_column :referral_logs, :referrer_payout_transaction_id, :integer
  end
end
