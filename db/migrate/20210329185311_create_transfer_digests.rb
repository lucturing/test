class CreateTransferDigests < ActiveRecord::Migration[6.1]
  def change
    create_table :transfer_digests do |t|
      t.references :user, null: false, index: true
      t.date :process_date, null: false
      t.datetime :delivered_at
      t.text :obj_ids, array: true, null: false, default: []

      t.timestamps
    end

    add_index :transfer_digests, %i[user_id process_date], unique: true
  end
end
