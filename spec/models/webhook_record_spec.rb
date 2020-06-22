# == Schema Information
#
# Table name: webhook_records
#
#  id         :bigint           not null, primary key
#  params     :jsonb
#  source     :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#

require 'rails_helper'

RSpec.describe WebhookRecord, type: :model do
end
