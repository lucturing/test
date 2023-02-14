class AddNewFieldsToCxComplaints < ActiveRecord::Migration[6.1]
  def change
    add_column :cx_complaints, :reported_to_regulatory_authority, :boolean, default: false
    add_column :cx_complaints, :escalate_to_piermont, :boolean, default: false
    add_column :cx_complaints, :date_of_resolution, :date
    add_column :cx_complaints, :received_by, :string
  end
end
