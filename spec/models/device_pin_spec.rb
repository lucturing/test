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

require 'rails_helper'

RSpec.describe DevicePin, type: :model do
  let(:device_pin) { build(:device_pin) }

  describe 'valid code' do
    it 'isnt valid if under 3 characters' do
      expect(device_pin).to be_valid
      device_pin.code = 123
      expect(device_pin).to_not be_valid
    end

    it 'isnt valid if over 6 characters' do
      expect(device_pin).to be_valid
      device_pin.code = 1234567
      expect(device_pin).to_not be_valid
    end

    it 'isnt valid if its not a number' do
      expect(device_pin).to be_valid
      device_pin.code = true
      expect(device_pin).to_not be_valid
      device_pin.code = 'abc123'
      expect(device_pin).to_not be_valid
    end
  end
end
