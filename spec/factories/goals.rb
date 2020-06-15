# == Schema Information
#
# Table name: goals
#
#  id                     :bigint           not null, primary key
#  archived_at            :datetime
#  auto_amount_in_cents   :integer          default(0), not null
#  auto_day_one           :integer
#  auto_day_two           :integer
#  auto_frequency         :string
#  auto_month_one         :integer
#  auto_month_two         :integer
#  auto_source_type       :string
#  auto_start_date        :date
#  autosave               :boolean          default(FALSE), not null
#  completed_at           :datetime
#  goal_type              :string           not null
#  nickname               :string           not null
#  target_amount_in_cents :integer          not null
#  target_date            :date
#  user_ids               :text             default([]), not null, is an Array
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  archiver_id            :integer
#  auto_source_id         :integer
#  creator_id             :integer          not null
#
# Indexes
#
#  index_goals_on_auto_start_date                             (auto_start_date)
#  index_goals_on_autosave_and_auto_day_one_and_auto_day_two  (autosave,auto_day_one,auto_day_two)
#  index_goals_on_completed_at                                (completed_at)
#  index_goals_on_target_date                                 (target_date)
#  index_goals_on_user_ids                                    (user_ids) USING gin
#

FactoryBot.define do
  factory :goal do
    goal_type { 'custom' }
    nickname { 'New Goal' }
    target_amount_in_cents { 10_000 }
    target_date { 1.year.from_now.to_date }
    autosave { false }
  end
end
