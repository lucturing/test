class UpdateHourlyApplicationMetricsToVersion3 < ActiveRecord::Migration[6.1]
  def change
    update_view :hourly_application_metrics, version: 3, revert_to_version: 2
  end
end
