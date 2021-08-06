class CreateCxComplaints < ActiveRecord::Migration[6.1]
  def change
    create_table :cx_complaints do |t|
      t.string :cx_lead
      t.integer :creator_id, null: false
      t.text :user_ids, array: true, null: false, default: []
      t.integer :conversation_id, null: false
      t.date :date_of_complaint, null: false
      t.text :description, null: false
      t.text :resolution, null: false
      t.boolean :raised_to_compliance, null: false
      t.string :status, null: false
      t.string :tag, null: false
      t.string :sub_tab, null: false

      t.timestamps
    end

    add_index :cx_complaints, :user_ids, using: :gin
  end
end
