# == Schema Information
#
# Table name: device_tokens
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE), not null
#  token      :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer          not null
#
# Indexes
#
#  index_device_tokens_on_active   (active)
#  index_device_tokens_on_token    (token)
#  index_device_tokens_on_user_id  (user_id)
#

class DeviceToken < ApplicationRecord
  belongs_to :user
  scope :active, -> { where(active: true) }
  scope :in_env, -> { where(env: ENV['SERVER_ENV']) }

  before_create :set_env

  def deactivate!
    update(active: false)
  end

  def set_env
    self.env = ENV['SERVER_ENV'] unless env.present?
  end
end
