# == Schema Information
#
# Table name: async_client_events
#
#  id           :bigint           not null, primary key
#  data         :jsonb            not null
#  name         :string           not null
#  processed_at :datetime
#  target       :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer          not null
#
# Indexes
#
#  index_async_client_events_on_user_id_and_processed_at  (user_id,processed_at)
#
require 'rails_helper'

RSpec.describe AsyncClientEvent, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
