# == Schema Information
#
# Table name: relationships
#
#  id                :bigint           not null, primary key
#  active            :boolean          default(TRUE)
#  relationship_type :string
#  team_name         :string
#  user_ids          :text             default([]), is an Array
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  creator_id        :integer          not null
#
# Indexes
#
#  index_relationships_on_active      (active)
#  index_relationships_on_creator_id  (creator_id)
#  index_relationships_on_user_ids    (user_ids) UNIQUE
#

require 'rails_helper'

RSpec.describe Relationship, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
