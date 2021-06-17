# == Schema Information
#
# Table name: relationships
#
#  id              :bigint           not null, primary key
#  active_at       :datetime
#  ended_at        :datetime
#  status          :string
#  user_ids        :text             default([]), is an Array
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  primary_user_id :integer
#
# Indexes
#
#  index_relationships_on_user_ids  (user_ids) UNIQUE
#

class Relationship < ApplicationRecord
  belongs_to :primary_user, class_name: 'User'
  has_many :admin_notes, as: :source
  has_one :bill_info
  has_many :categories

  scope :active, -> { where(ended_at: nil) }

  after_create :generate_categories
  after_commit :hive_subscribe, if: :should_update_hive?
  after_commit :upsert_team
  after_commit :touch_users

  class << self
    def create_couple(user:, partner:, status: 'dating')
      create(
        user_ids: [user.id, partner.id],
        primary_user_id: user.id,
        active_at: Time.now.utc,
        status: status
      )
    end
  end

  def touch_users
    users.map(&:touch_analytics)
  end

  def users
    @users ||= User.where(id: user_ids)
  end

  def generate_categories
    Category.generate_for_relationship(self)
  end

  def should_update_hive?
    saved_change_to_status? || saved_change_to_ended_at?
  end

  def hive_subscribe
    user_ids.map do |user_id|
      Users::HiveSubscribeJob.perform_later(id: user_id)
    end
  end

  def upsert_team
    existing_team = primary_user.teams.first
    team_name = existing_team&.name || primary_user.team_name

    if team_name.present?
      Teams::Upserter.new(
        existing_team,
        name: team_name,
        accounts: primary_user.accounts,
        members: users,
        creator: primary_user
      ).upsert
    end
  end
end
