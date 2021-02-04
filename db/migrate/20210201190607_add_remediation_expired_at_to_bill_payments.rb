class AddRemediationExpiredAtToBillPayments < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_payments, :remediation_expired_at, :datetime
  end
end
