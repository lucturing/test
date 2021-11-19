class UpdateOnboardingToFundingReportsToVersion4 < ActiveRecord::Migration[6.1]
  def change
    replace_view :onboarding_to_funding_reports, version: 4, revert_to_version: 3
  end
end
