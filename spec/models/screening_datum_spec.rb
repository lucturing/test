# == Schema Information
#
# Table name: screening_data
#
#  id           :bigint           not null, primary key
#  code         :string           not null
#  level        :string           not null
#  reason_codes :text             default([]), not null, is an Array
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer          not null
#
# Indexes
#
#  index_screening_data_on_user_id                     (user_id)
#  index_screening_data_on_user_id_and_code_and_level  (user_id,code,level) UNIQUE
#
require 'rails_helper'

RSpec.describe ScreeningDatum, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
