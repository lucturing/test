# == Schema Information
#
# Table name: device_pins
#
#  id          :bigint           not null, primary key
#  code        :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  pfm_user_id :integer
#
# Indexes
#
#  index_device_pins_on_code         (code)
#  index_device_pins_on_pfm_user_id  (pfm_user_id)
#

class DevicePin < ApplicationRecord
  belongs_to :pfm_user

  validates :code, length: { in: 4..6 }, numericality: true
end
