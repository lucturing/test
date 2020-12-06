class CreateBillCounterparties < ActiveRecord::Migration[6.0]
  def change
    create_table :bill_counterparties do |t|
      t.integer :account_id, null: false
      t.integer :creator_id, null: false
      t.string :street_address_1, null: false
      t.string :street_address_2
      t.string :city, null: false
      t.string :state, null: false
      t.string :zipcode, null: false
      t.string :bill_account_number
      t.string :name, null: false
      t.string :tp_id
      t.datetime :tp_registered_at
      t.integer :deleter_id
      t.string :deleter_type
      t.datetime :deleted_at

      t.timestamps
    end

    add_index :bill_counterparties, :account_id
    add_index :bill_counterparties, :tp_id
    add_index :bill_counterparties, :deleted_at
  end
end
