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
#  goal_type              :string           not null
#  nickname               :string           not null
#  target_amount_in_cents :integer          default(0), not null
#  target_date            :date             not null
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
#  index_goals_on_target_date                                 (target_date)
#  index_goals_on_user_ids                                    (user_ids) USING gin
#

FactoryBot.define do
  factory :goal do
    goal_type { "MyString" }
    nickname { "MyString" }
    target_amount_in_cents { 1 }
    target_date { "2020-02-06" }
    creator_id { 1 }
    user_ids { "MyText" }
    archived_at { "2020-02-06 16:23:32" }
    archiver_id { 1 }
    autosave { false }
    auto_amount_in_cents { 1 }
    auto_frequency { "MyString" }
    auto_day_one { 1 }
    auto_day_two { 1 }
    auto_start_date { "2020-02-06" }
    auto_source_id { 1 }
    auto_source_type { "MyString" }
  end
end
