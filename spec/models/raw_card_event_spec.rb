# == Schema Information
#
# Table name: raw_card_events
#
#  id            :bigint           not null, primary key
#  raw_response  :jsonb
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  card_event_id :bigint
#
# Indexes
#
#  index_raw_card_events_on_card_event_id  (card_event_id) UNIQUE
#
require 'rails_helper'

RSpec.describe RawCardEvent, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
