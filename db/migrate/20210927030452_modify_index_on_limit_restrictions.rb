class ModifyIndexOnLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    remove_index :limit_restrictions, [:limited_object_type, :limited_object_id, :limit_type]
    add_index :limit_restrictions, [:limited_object_type, :limited_object_id, :limit_type, :period], unique: true, name: 'unique_limit_restriction_lockout'
  end
end
