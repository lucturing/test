class CreateUserWaitlists < ActiveRecord::Migration[6.0]
  def change
    create_table :user_waitlists do |t|
      t.integer :user_id, null: false
      t.integer :waitlist_id, null: false

      t.timestamps
    end

    add_index :user_waitlists, [:user_id, :waitlist_id], unique: true
  end
end
