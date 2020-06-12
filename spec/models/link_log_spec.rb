# == Schema Information
#
# Table name: link_logs
#
#  id         :bigint           not null, primary key
#  data       :jsonb            not null
#  source     :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer          not null
#
# Indexes
#
#  index_link_logs_on_user_id  (user_id)
#

require 'rails_helper'

RSpec.describe LinkLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
