class UpdateHourlyApplicationMetricsToVersion2 < ActiveRecord::Migration[6.1]
  def change
    update_view :hourly_application_metrics, version: 2, revert_to_version: 1
  end
end
