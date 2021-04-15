# == Schema Information
#
# Table name: user_goals
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  goal_id    :bigint
#  user_id    :bigint
#
# Indexes
#
#  index_user_goals_on_goal_id              (goal_id)
#  index_user_goals_on_user_id              (user_id)
#  index_user_goals_on_user_id_and_goal_id  (user_id,goal_id)
#
class UserGoal < ApplicationRecord
  belongs_to :user
  belongs_to :goal
end
