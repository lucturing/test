# == Schema Information
#
# Table name: status_change_logs
#
#  id                       :bigint           not null, primary key
#  current_status           :string           not null
#  previous_status          :string           not null
#  previous_status_duration :integer          not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  conversation_id          :integer          not null
#
# Indexes
#
#  index_status_change_logs_on_previous_status  (previous_status)
#
require 'rails_helper'

RSpec.describe StatusChangeLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
