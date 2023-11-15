class CreateCxComplaintUndisputedTrans < ActiveRecord::Migration[7.0]
  def change
    create_table :cx_complaint_undisputed_trans do |t|
      t.belongs_to :cx_complaint, null: false, index: true
      t.belongs_to :tran, null: false, index: true

      t.timestamps
    end
  end
end
