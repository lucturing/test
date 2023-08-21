class AddUserSetLimitAtToLimitRestrictions < ActiveRecord::Migration[7.0]
  def change
    add_column :limit_restrictions, :user_set_limit_at, :datetime
    add_column :limit_restrictions, :user_set_restricted_mccs_at, :datetime
  end
end
