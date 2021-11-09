class CreateDailyApplicationMetrics < ActiveRecord::Migration[6.1]
  def change
    create_view :daily_application_metrics
  end
end
