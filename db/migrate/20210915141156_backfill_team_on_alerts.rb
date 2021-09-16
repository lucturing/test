class BackfillTeamOnAlerts < ActiveRecord::Migration[6.1]
  def change
    ct = Alert.count
    i = 0
    Alert.distinct(:user_id).pluck(:user_id).map do |user_id|
      i += 1
      if i % 1000 == 0
        Rails.logger.debug("Progress: #{i} / #{ct}")
      end
      user = User.find_by(id: user_id)
      next unless user
      Alert.where(user_id: user_id).update_all(team_id: user.teams.first&.id)
    end
  end
end
