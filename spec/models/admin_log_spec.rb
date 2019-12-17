# == Schema Information
#
# Table name: admin_logs
#
#  id         :bigint           not null, primary key
#  action     :string
#  browser    :string
#  controller :string
#  ip_address :string
#  note       :string
#  params     :jsonb
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  admin_id   :integer
#
# Indexes
#
#  index_admin_logs_on_admin_id  (admin_id)
#

require 'rails_helper'

RSpec.describe AdminLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
