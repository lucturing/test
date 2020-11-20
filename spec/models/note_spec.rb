# == Schema Information
#
# Table name: notes
#
#  id           :bigint           not null, primary key
#  body         :string           not null
#  creator_type :string           not null
#  source_type  :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#  source_id    :integer          not null
#
# Indexes
#
#  index_notes_on_source_id_and_source_type  (source_id,source_type)
#
require 'rails_helper'

RSpec.describe Note, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
