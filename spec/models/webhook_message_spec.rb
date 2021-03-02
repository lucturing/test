# == Schema Information
#
# Table name: webhook_messages
#
#  id            :bigint           not null, primary key
#  data          :jsonb            not null
#  message       :string           not null
#  processed_at  :datetime
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  api_client_id :integer          not null
#
require 'rails_helper'

RSpec.describe WebhookMessage, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
