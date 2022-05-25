class AllowCxComplaintSubTagToBeNil < ActiveRecord::Migration[6.1]
  def change
    change_column :cx_complaints, :sub_tag, :string, null: true
  end
end
