class AddInvitationTimestampsToAnalyticsProfile < ActiveRecord::Migration[6.1]
  def change
    add_column :analytics_profiles, :signup_flow, :string
    add_column :analytics_profiles, :signup_modality, :string
    add_column :analytics_profiles, :invited_partner_at, :datetime
    add_column :analytics_profiles, :claimed_invitation_at, :datetime
  end
end
