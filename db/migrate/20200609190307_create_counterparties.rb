class CreateCounterparties < ActiveRecord::Migration[6.0]
  def change
    create_table :counterparties do |t|
      t.string :name_on_account, null: false
      t.string :account_type, null: false
      t.integer :mask, null: false
      t.string :street_line_1
      t.string :street_line_2
      t.string :city
      t.string :state
      t.string :postal_code
      t.string :tp_id, null: false
      t.integer :creator_id, null: false

      t.timestamps
    end

    add_index :counterparties, :tp_id, unique: true
    add_index :counterparties, :creator_id, unique: true
  end
end
