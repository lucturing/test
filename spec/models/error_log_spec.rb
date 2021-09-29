# == Schema Information
#
# Table name: error_logs
#
#  id          :bigint           not null, primary key
#  data        :jsonb            not null
#  escalation  :string           default("none"), not null
#  location    :string
#  message     :text             not null
#  no_notify   :boolean          default(FALSE)
#  reviewed_at :datetime
#  source_type :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  source_id   :integer
#
# Indexes
#
#  index_error_logs_on_reviewed_at                (reviewed_at)
#  index_error_logs_on_source_id_and_source_type  (source_id,source_type)
#
require 'rails_helper'

RSpec.describe ErrorLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
