class RemoveMoreFieldsFromLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    remove_column :limit_restrictions, :creator_notes
    remove_column :limit_restrictions, :creator_type
  end
end
