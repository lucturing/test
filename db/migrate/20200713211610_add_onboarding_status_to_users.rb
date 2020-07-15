class AddOnboardingStatusToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :onboarding_status, :string
  end
end
