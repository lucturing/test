class CreateOnboardingToFundingReports < ActiveRecord::Migration[6.1]
  def change
    create_view :onboarding_to_funding_reports
  end
end
