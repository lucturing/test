# == Schema Information
#
# Table name: galileo_api_logs
#
#  id             :bigint           not null, primary key
#  response_data  :jsonb
#  source_type    :string
#  status         :string
#  status_code    :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  source_id      :integer
#  transaction_id :uuid             not null
#

class GalileoApiLog < ApplicationRecord
  belongs_to :source, polymorphic: true
end
