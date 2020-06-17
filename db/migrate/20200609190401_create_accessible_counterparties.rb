class CreateAccessibleCounterparties < ActiveRecord::Migration[6.0]
  def change
    create_table :accessible_counterparties do |t|
      t.integer :user_id, null: false
      t.integer :counterparty_id, null: false
      t.integer :added_by_id, null: false

      t.timestamps
    end

    add_index :accessible_counterparties,
              %i[user_id counterparty_id],
              unique: true
  end
end
