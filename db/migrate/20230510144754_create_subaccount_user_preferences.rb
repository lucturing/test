class CreateSubaccountUserPreferences < ActiveRecord::Migration[6.1]
  def change
    create_table :subaccount_user_preferences do |t|
      t.integer :subaccount_id, null: false
      t.integer :user_id, null: false
      t.integer :position, null: false, default: 0

      t.timestamps
    end
    add_index :subaccount_user_preferences, [:subaccount_id, :user_id], unique: true
    add_index :subaccount_user_preferences, [:subaccount_id, :position]
  end
end
