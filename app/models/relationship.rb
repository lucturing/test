# == Schema Information
#
# Table name: relationships
#
#  id                :bigint           not null, primary key
#  active            :boolean          default(TRUE)
#  relationship_type :string
#  team_name         :string
#  user_ids          :text             default([]), is an Array
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  creator_id        :integer          not null
#
# Indexes
#
#  index_relationships_on_active      (active)
#  index_relationships_on_creator_id  (creator_id)
#  index_relationships_on_user_ids    (user_ids) UNIQUE
#

class Relationship < ApplicationRecord
  belongs_to :primary_user, class_name: 'User'

  scope :active, -> { where(ended_at: nil) }

  after_create :log_creation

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

  def users
    @users ||= User.where(id: user_ids)
  end

  def log_creation
    ActivityEvent.create(
      user: primary_user,
      event: 'partner_claimed'
    )
  end
end
