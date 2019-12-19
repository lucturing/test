class CreateProducts < ActiveRecord::Migration[6.0]
  def change
    create_table :products do |t|
      t.string :name, null: false
      t.integer :external_id, null: false

      t.timestamps
    end

    add_index :products, :external_id, unique: true
  end
end
