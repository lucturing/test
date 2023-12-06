class AddReportedByToCxComplaints < ActiveRecord::Migration[7.0]
  def change
    add_column :cx_complaints, :reported_by, :string
    add_column :cx_complaints, :complaint_origin, :string, null: false, default: 'customer'
    add_column :cx_complaints, :escalated_to_piermont_at, :datetime

    add_index :cx_complaints, :complaint_origin
  end
end
