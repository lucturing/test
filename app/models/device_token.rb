# == Schema Information
#
# Table name: device_tokens
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE)
#  env        :string
#  name       :string
#  platform   :string
#  token      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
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
