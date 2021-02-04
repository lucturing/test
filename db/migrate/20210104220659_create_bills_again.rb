class CreateBillsAgain < ActiveRecord::Migration[6.0]
  def change
    drop_table :bills
    create_table :bills do |t|
      t.integer :amount_in_cents, null: false
      t.integer :day_one, null: false
      t.integer :day_two
      t.datetime :deleted_at
      t.string :frequency, null: false, default: 'monthly'
      t.integer :month_one
      t.integer :month_two
      t.date :starts_on, null: false
      t.integer :deleter_id
      t.integer :creator_id, null: false
      t.integer :original_trans_id
      t.string :name, null: false
      t.integer :bill_counterparty_id

      t.timestamps
    end

    add_index :bills, :original_trans_id
    add_index :bills, :bill_counterparty_id
    add_index :bills, :deleted_at
  end
end
