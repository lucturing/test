# == Schema Information
#
# Table name: alerts
#
#  id           :bigint           not null, primary key
#  actioned_at  :datetime
#  context      :string           default("informative")
#  deleted_at   :datetime
#  dismissed_at :datetime
#  event        :string           not null
#  expired_at   :datetime
#  expires_at   :datetime
#  meta         :jsonb            not null
#  read_at      :datetime
#  source_type  :string
#  subtitle     :string
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  source_id    :integer
#  team_id      :integer
#  user_id      :integer          not null
#
# Indexes
#
#  index_alerts_on_actioned_at                (actioned_at)
#  index_alerts_on_dismissed_at               (dismissed_at)
#  index_alerts_on_event                      (event)
#  index_alerts_on_expired_at                 (expired_at)
#  index_alerts_on_expires_at                 (expires_at)
#  index_alerts_on_source_id_and_source_type  (source_id,source_type)
#  index_alerts_on_user_id                    (user_id)
#  index_alerts_on_user_id_and_team_id        (user_id,team_id)
#

FactoryBot.define do
  factory :alert do
    user { build(:user) }
    title { 'MyString' }
    event { 'MyString' }

    trait :deleted do
      deleted_at { Time.current - 1.week }
    end

    trait :read do
      read_at { Time.current - 1.week }
    end

    trait :expired do
      expired_at { Time.current - 1.week }
    end

    trait :dismissed do
      dismissed_at { Time.current - 1.week }
    end

    trait :actioned do
      actioned_at { Time.current - 1.week }
    end

    trait :actionable do
      context { Alert.contexts[:actionable] }
    end

    trait :informative do
      context { Alert.contexts[:informative] }
    end
  end
end
