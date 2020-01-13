class AddCompletedOnboardingAtToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :completed_onboarding_at, :datetime
  end
end
