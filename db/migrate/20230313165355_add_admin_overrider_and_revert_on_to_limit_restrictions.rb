class AddAdminOverriderAndRevertOnToLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    add_column :limit_restrictions, :admin_overrider_id, :integer
    add_column :limit_restrictions, :revert_on, :date
    add_index :limit_restrictions, :revert_on
  end
end
