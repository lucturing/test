class CreateCards < ActiveRecord::Migration[6.0]
  def change
    create_table :cards do |t|
      t.integer :account_id, null: false
      t.integer :galileo_id, null: false
      t.string :number, null: false
      t.datetime :expiry_date
      t.integer :security_code

      t.timestamps
    end

    add_index :cards, :account_id
    add_index :cards, :galileo_id
  end
end
