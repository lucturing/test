class UpdateHourlyApplicationMetricsToVersion6 < ActiveRecord::Migration[6.1]
  def change
    update_view :hourly_application_metrics, version: 6, revert_to_version: 5
  end
end
