class CreateCxComplaintTrans < ActiveRecord::Migration[6.1]
  def change
    create_table :cx_complaint_trans do |t|
      t.integer :transaction_id

      t.timestamps
    end
  end
end
