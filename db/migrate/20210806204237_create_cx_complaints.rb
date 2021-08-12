class CreateCxComplaints < ActiveRecord::Migration[6.1]
  def change
    create_table :cx_complaints do |t|
      t.string :cx_lead
      t.string :creator_type, null: false
      t.integer :creator_id, null: false
      t.text :user_ids, array: true, null: false, default: []
      t.integer :user_id, null: false
      t.integer :conversation_id, null: false
      t.date :date_of_complaint, null: false
      t.text :description, null: false
      t.text :resolution, null: false
      t.boolean :raised_to_compliance, null: false
      t.string :status, null: false
      t.string :tag, null: false
      t.string :sub_tag, null: false

      t.timestamps
    end

    add_index :cx_complaints, :user_ids, using: :gin
  end
end
