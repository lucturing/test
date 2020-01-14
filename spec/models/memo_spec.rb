# == Schema Information
#
# Table name: memos
#
#  id          :bigint           not null, primary key
#  body        :string           not null
#  source_type :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  creator_id  :integer          not null
#  source_id   :integer          not null
#
# Indexes
#
#  index_memos_on_creator_id                 (creator_id)
#  index_memos_on_source_type_and_source_id  (source_type,source_id)
#

require 'rails_helper'

RSpec.describe Memo, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
