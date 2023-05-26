# == Schema Information
#
# Table name: external_api_logs
#
#  id             :bigint           not null, primary key
#  code           :string
#  response_data  :jsonb
#  service        :string
#  source_type    :string
#  status         :string
#  status_code    :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :integer
#  transaction_id :uuid             not null
#

require 'rails_helper'

RSpec.describe ExternalApiLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
