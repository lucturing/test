class CreateCxComplaints < ActiveRecord::Migration[6.1]
  def change
    create_table :cx_complaints do |t|
      t.string :cx_lead
      t.string :creator_type, null: false
      t.integer :creator_id, null: false
      t.integer :requester_id
      t.integer :conversation_id
      t.date :date_of_complaint, null: false
      t.text :description, null: false
      t.text :resolution
      t.boolean :raised_to_compliance, null: false, default: false
      t.string :status, null: false
      t.string :tag, null: false
      t.string :sub_tag, null: false

      t.timestamps
    end
  end
end
