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

  after_create :generate_bill_info_initial_state
  after_create :generate_categories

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

  def generate_bill_info_initial_state
    return true if bill_info.present?
    self.create_bill_info
  end

  def generate_categories
    Category.generate_for_relationship(self)
  end
end
