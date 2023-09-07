# == Schema Information
#
# Table name: embedding_versions
#
#  id          :bigint           not null, primary key
#  description :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
require 'rails_helper'

RSpec.describe EmbeddingVersion, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
