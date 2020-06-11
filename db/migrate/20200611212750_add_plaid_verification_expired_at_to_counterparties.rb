class AddPlaidVerificationExpiredAtToCounterparties < ActiveRecord::Migration[
  6.0
]
  def change
    add_column :counterparties, :plaid_verification_expired_at, :datetime
    add_index :counterparties, :plaid_verification_expired_at
  end
end
