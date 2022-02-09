# == Schema Information
#
# Table name: affiliates
#
#  id           :bigint           not null, primary key
#  default_slug :string
#  name         :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
require 'rails_helper'

RSpec.describe Affiliate, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
