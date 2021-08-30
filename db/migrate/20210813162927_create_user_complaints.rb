class CreateUserComplaints < ActiveRecord::Migration[6.1]
  def change
    create_table :user_complaints do |t|
      t.integer :cx_complaint_id, null: false
      t.integer :user_id, null: false

      t.timestamps
    end

    add_index :user_complaints, :cx_complaint_id
    add_index :user_complaints, :user_id
  end
end