# == Schema Information
#
# Table name: convo_categories
#
#  id                       :bigint           not null, primary key
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  conversation_category_id :integer
#  conversation_id          :integer
#
class ConvoCategory < ApplicationRecord
  belongs_to :convesation
  belongs_to :conversation_category
end
