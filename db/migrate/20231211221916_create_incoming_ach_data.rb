class CreateIncomingAchData < ActiveRecord::Migration[7.0]
  def change
    create_table :incoming_ach_data do |t|
      t.integer :account_id, null: false
      t.string :account_type
      t.integer :amount_in_cents, null: false
      t.string :bank_external_id
      t.string :company_desc
      t.string :company_external_id
      t.string :company_name
      t.datetime :external_created_at
      t.string :description
      t.date :effective_date
      t.string :external_id
      t.string :nacha_body
      t.string :name
      t.string :org_id
      t.string :original_transaction_id
      t.text :related_transaction_ids, null: false, array: true
      t.string :sec_code
      t.string :status
      t.string :trace_number
      t.string :transaction_code
      t.datetime :external_updated_at

      t.timestamps
    end

    add_index :incoming_ach_data, [:account_id, :effective_date]
  end
end
