# == Schema Information
#
# Table name: conversation_categories
#
#  id         :bigint           not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_conversation_categories_on_name  (name)
#
require 'rails_helper'

RSpec.describe ConversationCategory, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
