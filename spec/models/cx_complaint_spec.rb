# == Schema Information
#
# Table name: cx_complaints
#
#  id                   :bigint           not null, primary key
#  creator_type         :string           not null
#  cx_lead              :string
#  date_of_complaint    :date             not null
#  description          :text             not null
#  raised_to_compliance :boolean          default(FALSE), not null
#  resolution           :text             not null
#  status               :string           not null
#  sub_tag              :string           not null
#  tag                  :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  conversation_id      :integer          not null
#  creator_id           :integer          not null
#
require 'rails_helper'

RSpec.describe CxComplaint, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
