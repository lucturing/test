class AddFallbackFieldsToAutoInstance < ActiveRecord::Migration[7.0]
  def change
    add_column :automation_instances,
               :fallback_used,
               :boolean,
               default: false,
               null: false
    add_column :automation_instances, :fallback_amount_in_cents, :integer
  end
end
