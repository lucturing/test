class CreateCxComplaintTrans < ActiveRecord::Migration[6.1]
  def change
    create_table :cx_complaint_trans do |t|
      t.integer :tran_id, null: false
      t.integer :cx_complaint_id, null: false

      t.timestamps
    end
  end
end
