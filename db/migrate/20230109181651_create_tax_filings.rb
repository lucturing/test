class CreateTaxFilings < ActiveRecord::Migration[6.1]
  def change
    create_table :tax_filings do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :year, null: false
      t.string :status, default: "NOT_STARTED"
      t.string :filing_type
      t.string :state_return_status
      t.string :federal_return_status
      t.date :last_federal_submission_date
      t.date :last_state_submission_date
      t.string :state_filed_in
      t.datetime :filing_started_at
      t.datetime :filing_submitted_at
      t.datetime :filing_completed_at
      t.datetime :filing_cancelled_at
      t.bigint :parent_id

      t.timestamps
    end

    add_index :tax_filings, [:user_id, :year], unique: true
    add_index :tax_filings, :parent_id
  end
end
