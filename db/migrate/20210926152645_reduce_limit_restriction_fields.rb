class ReduceLimitRestrictionFields < ActiveRecord::Migration[6.1]
  def change
    remove_column :limit_restrictions, :activate_on
    remove_column :limit_restrictions, :activated_at
    remove_column :limit_restrictions, :deactivate_on
    remove_column :limit_restrictions, :deactivated_at
    remove_column :limit_restrictions, :creator_id
  end
end
