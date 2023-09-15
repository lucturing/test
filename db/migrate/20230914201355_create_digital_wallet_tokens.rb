class CreateDigitalWalletTokens < ActiveRecord::Migration[7.0]
  def change
    create_table :digital_wallet_tokens do |t|
      t.string :external_id, null: false
      t.references :card, null: false, index: true
      t.jsonb :fulfillment, null: false, default: {}
      t.string :status, null: false
      t.string :token_requestor_id
      t.string :token_requestor_name, index: true

      t.timestamps
    end

    add_index :digital_wallet_tokens, [:card_id, :status]
  end
end
