class UpdateOnboardingToFundingReportsToVersion7 < ActiveRecord::Migration[6.1]
  def change
    drop_view :daily_application_metrics, revert_to_version: 5
    drop_view :hourly_application_metrics, revert_to_version: 5
    update_view :onboarding_to_funding_reports, version: 7, revert_to_version: 6
    create_view :daily_application_metrics, version: 5
    create_view :hourly_application_metrics, version: 5
  end
end
