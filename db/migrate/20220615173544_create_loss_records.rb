class CreateLossRecords < ActiveRecord::Migration[6.1]
  def change
    create_table :loss_records do |t|
      t.string :category, null: false
      t.integer :loss_in_cents, null: false
      t.references :account

      t.timestamps
    end

    add_index :loss_records, :category
  end
end
