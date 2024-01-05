class AddDeletedByFeatureDisablerToAutomations < ActiveRecord::Migration[7.0]
  def change
    add_column :automations, :deleted_by_feature_disabler, :boolean, null: false, default: false
  end
end
