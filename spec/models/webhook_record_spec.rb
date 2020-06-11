# == Schema Information
#
# Table name: webhook_records
#
#  id           :bigint           not null, primary key
#  params       :jsonb
#  processed_at :datetime
#  source       :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_webhook_records_on_source_and_processed_at  (source,processed_at)
#

require 'rails_helper'

RSpec.describe WebhookRecord, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
