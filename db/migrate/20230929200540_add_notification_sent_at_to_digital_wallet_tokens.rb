class AddNotificationSentAtToDigitalWalletTokens < ActiveRecord::Migration[7.0]
  def change
    add_column :digital_wallet_tokens, :card_owner_notified_at, :datetime
  end
end
