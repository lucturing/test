class RelaxNotNullOnAnalytics < ActiveRecord::Migration[6.1]
  def change
    change_column :analytics_events, :reportable_identity_id, :integer, null: true
  end
end
