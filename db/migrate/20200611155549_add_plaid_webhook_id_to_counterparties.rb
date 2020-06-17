class AddPlaidWebhookIdToCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :counterparties, :plaid_webhook_id, :string
  end
end
