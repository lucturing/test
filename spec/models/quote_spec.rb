# == Schema Information
#
# Table name: quotes
#
#  id         :bigint           not null, primary key
#  author     :string           not null
#  title      :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_quotes_on_title  (title) UNIQUE
#

require 'rails_helper'

RSpec.describe Quote, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
