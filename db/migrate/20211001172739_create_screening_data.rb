class CreateScreeningData < ActiveRecord::Migration[6.1]
  def change
    create_table :screening_data do |t|
      t.integer :user_id, null: false
      t.string :code, null: false
      t.string :level, null: false
      t.text :reason_codes, array: true, null: false, default: []

      t.timestamps
    end

    add_index :screening_data, :user_id
    add_index :screening_data, [:user_id, :code, :level], unique: true
  end
end
