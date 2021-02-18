class CreatePossibleTrans < ActiveRecord::Migration[6.0]
  def change
    create_table :possible_trans do |t|
      t.integer :account_id, null: false
      t.string :name, null: false
      t.string :description
      t.date :occurred_at, null: false
      t.integer :bill_payment_id
      t.integer :category_id
      t.integer :check_deposit_id
      t.integer :goal_id
      t.integer :prediction_item_id, null: false
      t.integer :transfer_id
      t.integer :amount_in_cents, null: false
      t.integer :display_date, null: false

      t.timestamps
    end

    add_index :possible_trans, :account_id
    add_index :possible_trans, :bill_payment_id
    add_index :possible_trans, :category_id
    add_index :possible_trans, :check_deposit_id
    add_index :possible_trans, :goal_id
    add_index :possible_trans, :prediction_item_id
    add_index :possible_trans, :transfer_id
    add_index :possible_trans, :occurred_at
  end
end
