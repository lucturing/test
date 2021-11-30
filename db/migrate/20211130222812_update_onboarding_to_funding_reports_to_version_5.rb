class UpdateOnboardingToFundingReportsToVersion5 < ActiveRecord::Migration[6.1]
  def change
    drop_view :daily_application_metrics, revert_to_version: 3
    drop_view :hourly_application_metrics, revert_to_version: 3
    update_view :onboarding_to_funding_reports, version: 5, revert_to_version: 4
    create_view :daily_application_metrics, version: 4
    create_view :hourly_application_metrics, version: 4
  end
end