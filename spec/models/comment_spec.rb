# == Schema Information
#
# Table name: comments
#
#  id              :bigint           not null, primary key
#  body            :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  conversation_id :integer
#  creator_id      :integer          not null
#
# Indexes
#
#  index_comments_on_conversation_id  (conversation_id)
#  index_comments_on_creator_id       (creator_id)
#

require 'rails_helper'

RSpec.describe Comment, type: :model do

end
