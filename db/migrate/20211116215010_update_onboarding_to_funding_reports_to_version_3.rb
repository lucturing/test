class UpdateOnboardingToFundingReportsToVersion3 < ActiveRecord::Migration[6.1]
  def change
    drop_view :daily_application_metrics, revert_to_version: 2
    drop_view :hourly_application_metrics, revert_to_version: 2
    update_view :onboarding_to_funding_reports, version: 3, revert_to_version: 2
    create_view :daily_application_metrics, version: 3
    create_view :hourly_application_metrics, version: 3
  end
end
