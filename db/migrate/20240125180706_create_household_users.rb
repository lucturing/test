class CreateHouseholdUsers < ActiveRecord::Migration[7.0]
  def change
    create_table :household_users do |t|
      t.belongs_to :user, null: false
      t.belongs_to :household, null: false
      t.string :role, default: 'member', null: false

      t.timestamps
    end
    
    add_index :household_users, %i[user_id household_id], unique: true
    add_index :household_users, %i[user_id household_id role]
  end
end
