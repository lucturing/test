class CreateExternalAccounts < ActiveRecord::Migration[6.0]
  def change
    create_table :external_accounts do |t|
      t.string :plaid_institution_id
      t.string :plaid_access_token
      t.string :plaid_id
      t.string :plaid_public_token
      t.string :plaid_webhook_id
      t.integer :account_id
      t.integer :balance_in_cents
      t.integer :apr_percentage_x_100
      t.string :apr_type
      t.integer :balance_in_cents_subject_to_apr
      t.integer :interest_charge_amount_in_cents
      t.boolean :is_overdue
      t.integer :last_payment_amount_in_cents
      t.date :last_payment_date
      t.integer :last_statement_balance_in_cents
      t.string :last_statement_issue_date
      t.integer :minimum_payment_amount_in_cents
      t.date :next_payment_due_date
      t.integer :creator_id
      t.datetime :last_data_update_at

      t.timestamps
    end

    add_index :external_accounts, :account_id
    add_index :external_accounts, :plaid_access_token
    add_index :external_accounts, :plaid_webhook_id
    add_index :external_accounts, :creator_id
  end
end
