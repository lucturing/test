# == Schema Information
#
# Table name: fake_generators
#
#  id           :bigint           not null, primary key
#  job_data     :jsonb
#  job_type     :string
#  processed_at :datetime
#  result_data  :jsonb
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
require 'rails_helper'

RSpec.describe FakeGenerator, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
