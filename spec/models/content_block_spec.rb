# == Schema Information
#
# Table name: content_blocks
#
#  id           :bigint           not null, primary key
#  content      :text             not null
#  content_type :string           default("markdown"), not null
#  key          :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_content_blocks_on_key  (key) UNIQUE
#
require 'rails_helper'

RSpec.describe ContentBlock, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
