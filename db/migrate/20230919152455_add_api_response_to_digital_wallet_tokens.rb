class AddApiResponseToDigitalWalletTokens < ActiveRecord::Migration[7.0]
  def change
    # Full response from TP
    add_column :digital_wallet_tokens, :api_response, :jsonb, default: {}, null: false
    # Device data
    add_column :digital_wallet_tokens, :device_name, :string
    add_column :digital_wallet_tokens, :device_type, :string
    add_column :digital_wallet_tokens, :device_location, :string
    add_column :digital_wallet_tokens, :device_id, :string
    # Tokenization data
    add_column :digital_wallet_tokens, :pan_reference_id, :string
    add_column :digital_wallet_tokens, :token_reference_id, :string
    add_column :digital_wallet_tokens, :token_pan_last4, :string
    add_column :digital_wallet_tokens, :network, :string
    # Timestamps
    add_column :digital_wallet_tokens, :external_created_at, :datetime
    add_column :digital_wallet_tokens, :external_updated_at, :datetime
  end
end
