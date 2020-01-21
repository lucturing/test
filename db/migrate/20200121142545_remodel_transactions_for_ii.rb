class RemodelTransactionsForIi < ActiveRecord::Migration[6.0]
  def change
    remove_column :trans, :authorized_at
    remove_column :trans, :billing_amount_in_cents
    remove_column :trans, :billing_currency_code
    remove_column :trans, :gal_trans_code
    remove_column :trans, :merchant_desc
    remove_column :trans, :provider_timestamp
    remove_column :trans, :settle_amount_in_cents
    remove_column :trans, :settle_currency_code
    remove_column :trans, :external_trans_id
    remove_column :trans, :gal_ach_transaction_id
    remove_column :trans, :gal_card_id
    remove_column :trans, :gal_merchant_id
    remove_column :trans, :gal_original_auth_id
    remove_column :trans, :gal_source_id
    remove_column :trans, :gal_terminal_id
    remove_column :trans, :provider_id
    rename_column :trans, :posted_at, :occurred_at
    add_column :trans, :pending, :boolean, default: false
    add_index :trans, :pending
  end
end
