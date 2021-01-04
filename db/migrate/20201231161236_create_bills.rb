class CreateBills < ActiveRecord::Migration[6.0]
  def change
    create_table :bills do |t|
      t.string :name, null: false
      t.integer :amount_in_cents, null: false
      t.integer :day_one, null: false
      t.integer :day_two
      t.datetime :deleted_at
      t.integer :deleter_id
      t.string :frequency, null: false
      t.integer :month_one
      t.integer :month_two
      t.integer :creator_id, null: false
      t.integer :bill_counterparty_id
      t.datetime :auto_pay_enabled_at

      t.timestamps
    end

    add_index :bills, :bill_counterparty_id
    add_index :bills, :auto_pay_enabled_at
  end
end
