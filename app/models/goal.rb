# == Schema Information
#
# Table name: goals
#
#  id                                :bigint           not null, primary key
#  additional_data                   :jsonb            not null
#  goal_type                         :string           not null
#  initial_target_date               :datetime         not null
#  monthly_contribution_in_cents     :bigint           default(0), not null
#  monthly_contribution_shared_split :float
#  name                              :string           not null
#  ownership                         :string           default("personal"), not null
#  primary_contribution_in_cents     :bigint           default(0), not null
#  secondary_contribution_in_cents   :bigint
#  target_accounts                   :string
#  target_amount_in_cents            :bigint           default(0), not null
#  user_ids                          :text             default([]), not null, is an Array
#  visibility                        :string           default("private"), not null
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#
# Indexes
#
#  index_goals_on_goal_type   (goal_type)
#  index_goals_on_ownership   (ownership)
#  index_goals_on_user_ids    (user_ids)
#  index_goals_on_visibility  (visibility)
#

class Goal < ApplicationRecord
  belongs_to :creator, class_name: 'User'
  belongs_to :archiver, class_name: 'User', optional: true
  belongs_to :auto_source, class_name: 'Account', optional: true

  validates_presence_of :goal_type, :nickname, :target_amount_in_cents, :target_date, :user_ids, :creator_id
end
