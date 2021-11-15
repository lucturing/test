class UpdateOnboardingToFundingReportsToVersion2 < ActiveRecord::Migration[6.1]
  def change
    # When column names change in a view that other views depend on, 
    # we need to drop them first before making the changes 
    # (discussion: https://github.com/scenic-views/scenic/pull/218)
    
    drop_view :daily_application_metrics, revert_to_version: 1
    drop_view :hourly_application_metrics, revert_to_version: 1
    update_view :onboarding_to_funding_reports, version: 2, revert_to_version: 1
    create_view :daily_application_metrics, version: 2
    create_view :hourly_application_metrics, version: 2
  end
end
