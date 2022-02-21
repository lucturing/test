class UpdateDailyApplicationMetricsToVersion7 < ActiveRecord::Migration[6.1]
  def change
    update_view :daily_application_metrics, version: 7, revert_to_version: 6
  end
end
