class CreateCardIssueRecords < ActiveRecord::Migration[6.0]
  def change
    create_table :card_issue_records do |t|
      t.integer :account_id
      t.integer :user_id
      t.string :idempotency_key
      t.datetime :processed_at

      t.timestamps
    end
    add_index :card_issue_records, %i[account_id user_id]
    add_index :card_issue_records, :idempotency_key, unique: true
  end
end
