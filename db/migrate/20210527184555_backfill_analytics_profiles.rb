class BackfillAnalyticsProfiles < ActiveRecord::Migration[6.1]
  def up
    User.all.find_each do |user|
      begin
        user.initialize_identity
      rescue ActiveRecord::RecordNotUnique
        analytics_profile
      end
    end
  end
end
