# == Schema Information
#
# Table name: activity_streams
#
#  id           :bigint           not null, primary key
#  event        :string           not null
#  meta         :jsonb            not null
#  processed_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer
#
# Indexes
#
#  index_activity_streams_on_event         (event)
#  index_activity_streams_on_processed_at  (processed_at)
#  index_activity_streams_on_user_id       (user_id)
#

require 'rails_helper'

RSpec.describe ActivityEvent, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
