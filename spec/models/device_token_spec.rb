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

require 'rails_helper'

RSpec.describe DeviceToken, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
