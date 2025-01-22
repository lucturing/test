class AddFallbackToAutomations < ActiveRecord::Migration[7.0]
  def change
    add_column :automations,
               :fallback_to_ats,
               :boolean,
               null: false,
               default: false
  end
end
