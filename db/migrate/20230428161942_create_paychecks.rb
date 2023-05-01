

class CreatePaychecks < ActiveRecord::Migration[6.1]
  def change
    create_table :paychecks do |t|
      t.references :account, null: false, foreign_key: true
      t.references :owner, null: true, foreign_key: { to_table: :users }
      t.references :creator, null: false, foreign_key: { to_table: :users }
      t.string :name
      t.date :starts_on
      t.string :frequency, null: false
      t.integer :day_one, null: false
      t.integer :day_two
      t.integer :amount_in_cents
      t.datetime :activated_at
      t.datetime :deleted_at

      t.timestamps
    end
  end
end
