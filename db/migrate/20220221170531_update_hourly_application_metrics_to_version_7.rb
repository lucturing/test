class UpdateHourlyApplicationMetricsToVersion7 < ActiveRecord::Migration[6.1]
  def change
    update_view :hourly_application_metrics, version: 7, revert_to_version: 6
  end
end
