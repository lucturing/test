class AddRestrictedMccsToLimitRestrictions < ActiveRecord::Migration[6.1]
  def change
    add_column :limit_restrictions, :restricted_mccs, :text, array: true, default: []
  end
end
