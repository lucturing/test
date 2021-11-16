class CreateHourlyApplicationMetrics < ActiveRecord::Migration[6.1]
  def change
    create_view :hourly_application_metrics
  end
end
