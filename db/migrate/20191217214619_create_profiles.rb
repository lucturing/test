class CreateProfiles < ActiveRecord::Migration[6.0]
  def change
    create_table :profiles do |t|
      t.integer :user_id, null: false
      t.date :date_of_birth
      t.string :street_address_1
      t.string :street_address_2
      t.string :zipcode
      t.string :city
      t.string :state

      t.timestamps
    end

    add_index :profiles, :user_id, unique: true
  end
end
