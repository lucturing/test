class AddDuuidToAnalyticsEvents < ActiveRecord::Migration[6.0]
  def change
    add_column :analytics_events, :duuid, :string
  end
end
