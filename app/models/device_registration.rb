# == Schema Information
#
# Table name: device_registrations
#
#  id         :bigint           not null, primary key
#  duuid      :string           not null
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer          not null
#
# Indexes
#
#  index_device_registrations_on_duuid    (duuid)
#  index_device_registrations_on_user_id  (user_id)
#
class DeviceRegistration < ApplicationRecord
  belongs_to :user
end
