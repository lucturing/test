class CreateCheckDeposits < ActiveRecord::Migration[6.0]
  def change
    create_table :check_deposits do |t|
      t.integer :creator_id, null: false
      t.integer :to_id, null: false
      t.string :to_type, null: false
      t.integer :amount_in_cents, null: false
      t.string :memo
      t.string :front_image_file_name
      t.string :back_image_file_name
      t.string :tp_id
      t.datetime :submitted_at
      t.string :os_name
      t.string :os_version
      t.string :front_tp_file_id
      t.string :back_tp_file_id
      t.timestamps
    end

    add_index :check_deposits, :creator_id
    add_index :check_deposits, %i[to_id to_type]
    add_index :check_deposits, :tp_id, unique: true
  end
end
